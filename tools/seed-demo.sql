-- DevLink demo data (synthetic only). Safe to run again: every step checks before it writes.
-- Fixes projects whose requirements did not match their titles and adds the missing stages:
-- a revision round, Arabic projects (open with applicants, open without), and an Arabic
-- engagement completed with reviews. Uses the existing dev customer and programmers.
-- Run: sqlcmd -f 65001 -b -d DevLink -i seed-demo.sql   (take a verified backup first)
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @customer int = (SELECT UserId FROM Posts WHERE Title = N'Online ordering for a falafel shop in Ramallah');
DECLARE @yousef int = (SELECT ProgrammerId FROM Engagements WHERE ProjectTitle = N'Online ordering for a falafel shop in Ramallah');
DECLARE @hala int = (SELECT ProgrammerId FROM Engagements WHERE ProjectTitle = N'Loyalty card page for a coffee kiosk');
IF @customer IS NULL OR @yousef IS NULL OR @hala IS NULL
BEGIN
    RAISERROR(N'The dev accounts this seed builds on were not found.', 16, 1);
    RETURN;
END

DECLARE @now datetime2 = SYSUTCDATETIME();

BEGIN TRANSACTION;

-- 0. A long title that read like test data gets a real one (still long, so wrapping stays covered).
UPDATE Posts SET Title = N'Season price list and wholesale requests for an olive oil cooperative in the hills near Nablus' WHERE Title = N'A very long project title that keeps going to test wrapping on narrow screens for an olive oil cooperative';
UPDATE Engagements SET ProjectTitle = N'Season price list and wholesale requests for an olive oil cooperative in the hills near Nablus' WHERE ProjectTitle = N'A very long project title that keeps going to test wrapping on narrow screens for an olive oil cooperative';

-- 1. Requirements and descriptions that match each project ---------------------------------

DECLARE @fix TABLE (Title nvarchar(120), Problem nvarchar(2000), Target nvarchar(1000));
INSERT @fix VALUES
 (N'Stock tracker for a family pharmacy',
  N'We track medicines in a paper notebook. We find expired boxes on the shelf and run out of common medicines before the supplier visits.',
  N'The pharmacist and one assistant, working from a desktop and a phone.'),
 (N'Website for a carpentry workshop in Jenin',
  N'Customers only find us through word of mouth. We want a simple site that shows our work and lets people send an enquiry.',
  N'Families and small businesses in Jenin looking for custom furniture.'),
 (N'Menu and ordering page for a juice bar',
  N'At lunch the queue is long and people leave. We want customers to order ahead and pick up without waiting.',
  N'Students and office workers near the juice bar, ordering from their phones.'),
 (N'Season price list and wholesale requests for an olive oil cooperative in the hills near Nablus',
  N'Buyers ask by phone what oil we have this season and at what price. We want one page that answers that and takes wholesale requests.',
  N'Shops and families who buy olive oil by the tin, and the cooperative''s two staff.');

UPDATE p SET ProblemStatement = f.Problem, Content = f.Problem, TargetUsers = f.Target
FROM Posts p JOIN @fix f ON f.Title = p.Title
WHERE p.UserId = @customer AND (p.ProblemStatement <> f.Problem OR p.TargetUsers IS NULL OR p.TargetUsers <> f.Target);

DECLARE @req TABLE (Title nvarchar(120), SortOrder int, Text nvarchar(300));
INSERT @req VALUES
 (N'Stock tracker for a family pharmacy', 1, N'The pharmacist can add a delivery of medicines with quantity and expiry date.'),
 (N'Stock tracker for a family pharmacy', 2, N'The tracker lists every medicine that expires within 60 days.'),
 (N'Stock tracker for a family pharmacy', 3, N'The tracker warns when a medicine drops below its minimum count.'),
 (N'Website for a carpentry workshop in Jenin', 1, N'Visitors can see the workshop''s services and opening hours on a phone.'),
 (N'Website for a carpentry workshop in Jenin', 2, N'Each enquiry from the contact form reaches the owner within one minute.'),
 (N'Website for a carpentry workshop in Jenin', 3, N'The owner can add a finished piece with photos without a developer.'),
 (N'Website for a carpentry workshop in Jenin', 4, N'Every page shows a map pin and a call button.'),
 (N'Menu and ordering page for a juice bar', 1, N'Customers can see the menu with prices on a phone.'),
 (N'Menu and ordering page for a juice bar', 2, N'Customers can order ahead and choose a pickup time.'),
 (N'Menu and ordering page for a juice bar', 3, N'The counter tablet plays a sound for each new order.'),
 (N'Season price list and wholesale requests for an olive oil cooperative in the hills near Nablus', 1, N'Buyers can see this season''s oil, tin sizes and prices.'),
 (N'Season price list and wholesale requests for an olive oil cooperative in the hills near Nablus', 2, N'Wholesale buyers can send an order request with quantities.'),
 (N'Season price list and wholesale requests for an olive oil cooperative in the hills near Nablus', 3, N'Staff can update the stock after each pressing day from a phone.');

UPDATE c SET Text = r.Text
FROM AcceptanceCriteria c JOIN Posts p ON p.Id = c.PostId JOIN @req r ON r.Title = p.Title AND r.SortOrder = c.SortOrder
WHERE p.UserId = @customer AND c.Text <> r.Text;

-- The agreed copy inside each engagement (requirement 5 of the carpentry site came from an accepted scope change).
UPDATE c SET Text = r.Text
FROM EngagementCriteria c JOIN Engagements e ON e.Id = c.EngagementId JOIN @req r ON r.Title = e.ProjectTitle AND r.SortOrder = c.SortOrder
WHERE e.CustomerId = @customer AND c.Text <> r.Text;

UPDATE i SET Evidence = N'The tablet plays a chime for each order, but browsers stay silent until staff tap the page once after opening it.'
FROM EngagementDeliveryItems i JOIN EngagementCriteria c ON c.Id = i.CriterionId JOIN Engagements e ON e.Id = c.EngagementId
WHERE e.ProjectTitle = N'Menu and ordering page for a juice bar' AND c.SortOrder = 3 AND i.Evidence LIKE N'Blocked: the SMS provider%';

DECLARE @prop TABLE (Title nvarchar(120), ProgrammerId int, Proposal nvarchar(2000));
INSERT @prop VALUES
 (N'Loyalty card page for a coffee kiosk', @hala, N'I will build a small web page that reads the code on each card, keeps the stamp count on the server, and gives the owner a reset button behind a PIN.'),
 (N'Price list page for a car wash', @yousef, N'I will build one fast page with the services and prices, plus a simple owner screen to change prices, and test the load time on a slow connection.'),
 (N'Menu and table QR codes for a small cafe', @yousef, N'I will build the bilingual menu first, print-ready QR codes for each table, and an owner switch to hide items that ran out.'),
 (N'Website for a carpentry workshop in Jenin', @yousef, N'I will build a light site with services, hours and a map, a contact form that emails the owner, and an easy page for adding finished work.'),
 (N'Menu and ordering page for a juice bar', @hala, N'I will build the menu and the order-ahead flow first, then the counter tablet view with a sound for each order, and test it during a real lunch hour.');

UPDATE a SET Proposal = pr.Proposal
FROM PostApplications a JOIN Posts p ON p.Id = a.PostId JOIN @prop pr ON pr.Title = p.Title AND pr.ProgrammerId = a.ProgrammerId
WHERE p.UserId = @customer AND a.Status = N'Accepted' AND a.Proposal <> pr.Proposal;

-- 2. A revision round on the cafe QR menu ---------------------------------------------------

DECLARE @cafe int = (SELECT Id FROM Engagements WHERE ProjectTitle = N'Menu and table QR codes for a small cafe' AND CustomerId = @customer);
IF @cafe IS NOT NULL AND NOT EXISTS (SELECT 1 FROM EngagementDeliveries WHERE EngagementId = @cafe)
BEGIN
    DECLARE @d1 datetime2 = DATEADD(day, -2, @now), @r1 datetime2 = DATEADD(day, -1, @now);
    INSERT EngagementDeliveries (EngagementId, Round, Note, CreatedAt, ReviewedAt)
    VALUES (@cafe, 1, N'The menu is live on the demo link and the QR codes are in the shared folder, one per table.', @d1, @r1);
    DECLARE @cafeDelivery int = SCOPE_IDENTITY();

    INSERT EngagementDeliveryItems (DeliveryId, CriterionId, Claim, Evidence, Decision, ReviewNote, Waived)
    SELECT @cafeDelivery, c.Id, N'Met',
        CASE c.SortOrder WHEN 1 THEN N'https://cafe-demo.example.test/menu?table=1 (codes for tables 1-12 in the folder)'
                         WHEN 2 THEN N'Language switch at the top of the menu; every item has both names.'
                         ELSE N'Owner screen at /owner has a Hide switch on each item.' END,
        CASE c.SortOrder WHEN 2 THEN N'Revise' ELSE N'Accept' END,
        CASE c.SortOrder WHEN 2 THEN N'Arabic names are cut off on small phones; please let them wrap.' END,
        0
    FROM EngagementCriteria c WHERE c.EngagementId = @cafe AND c.Status = N'Open';

    UPDATE EngagementCriteria
    SET Status = CASE SortOrder WHEN 2 THEN N'NeedsRevision' ELSE N'Accepted' END,
        AcceptedAt = CASE SortOrder WHEN 2 THEN NULL ELSE @r1 END
    WHERE EngagementId = @cafe AND Status = N'Open';

    UPDATE Engagements SET RevisionsUsed = 1, Status = N'Active', UpdatedAt = @r1 WHERE Id = @cafe;

    INSERT EngagementEvents (EngagementId, ActorId, Type, Message, CreatedAt) VALUES
     (@cafe, @yousef, N'Delivered', N'Delivery 1 submitted: 3 of 3 requirements marked met.', @d1),
     (@cafe, @customer, N'RevisionRequested', N'Revision 1 of 2 requested: 1 requirement needs changes, 2 accepted.', @r1);

    INSERT EngagementMessages (EngagementId, SenderId, Body, CreatedAt) VALUES
     (@cafe, @customer, N'شكرًا، القائمة ممتازة. فقط الأسماء العربية تنقطع على الهواتف الصغيرة.', DATEADD(minute, 5, @r1)),
     (@cafe, @yousef, N'تمام، سأجعل الأسماء تلتف على سطرين وأرسل التسليم الثاني غدًا.', DATEADD(minute, 40, @r1));
END

-- 3. Arabic projects ------------------------------------------------------------------------

DECLARE @barber nvarchar(120) = N'تطبيق حجز مواعيد لصالون حلاقة في الخليل';
IF NOT EXISTS (SELECT 1 FROM Posts WHERE Title = @barber AND UserId = @customer)
BEGIN
    DECLARE @c1 datetime2 = DATEADD(day, -3, @now);
    INSERT Posts (UserId, Title, Content, ProblemStatement, TargetUsers, BudgetMin, BudgetMax, DeadlineDays, CreatedAt, IsDeleted, IsClosed, Status)
    VALUES (@customer, @barber,
        N'الزبائن ينتظرون ساعة أو أكثر يوم الخميس، ونرد على الهاتف طوال اليوم. نريد حجزًا بسيطًا من الهاتف.',
        N'الزبائن ينتظرون ساعة أو أكثر يوم الخميس، ونرد على الهاتف طوال اليوم. نريد حجزًا بسيطًا من الهاتف.',
        N'زبائن الصالون في الخليل، وصاحب الصالون واثنان من الحلاقين.',
        300, 550, 21, @c1, 0, 0, N'Approved');
    DECLARE @barberId int = SCOPE_IDENTITY();

    INSERT AcceptanceCriteria (PostId, SortOrder, Text) VALUES
     (@barberId, 1, N'يستطيع الزبون حجز موعد من الهاتف في أقل من دقيقة.'),
     (@barberId, 2, N'يرى كل حلاق مواعيده لليوم على هاتفه.'),
     (@barberId, 3, N'لا يمكن حجز الموعد نفسه مرتين.');

    INSERT PostApplications (PostId, ProgrammerId, Proposal, Price, DurationDays, Status, CreatedAt) VALUES
     (@barberId, @hala, N'سأبني صفحة حجز سريعة بالعربية أولًا، ثم شاشة لكل حلاق، وأختبر الحجز المزدوج قبل التسليم.', 420, 14, N'Pending', DATEADD(day, 1, @c1)),
     (@barberId, @yousef, N'I will build the booking page in Arabic and English, a daily view for each barber, and lock each slot on the server so it cannot be booked twice.', 500, 18, N'Pending', DATEADD(day, 2, @c1));

    INSERT ApplicationCriterionResponses (ApplicationId, CriterionId, Response, Note)
    SELECT a.Id, c.Id,
        CASE WHEN a.ProgrammerId = @yousef AND c.SortOrder = 2 THEN N'NeedsClarification' ELSE N'WillMeet' END,
        CASE WHEN a.ProgrammerId = @yousef AND c.SortOrder = 2 THEN N'Should barbers sign in, or open a private link?' END
    FROM PostApplications a JOIN AcceptanceCriteria c ON c.PostId = a.PostId
    WHERE a.PostId = @barberId;
END

DECLARE @law nvarchar(120) = N'موقع تعريفي لمكتب محاماة في رام الله';
IF NOT EXISTS (SELECT 1 FROM Posts WHERE Title = @law AND UserId = @customer)
BEGIN
    INSERT Posts (UserId, Title, Content, ProblemStatement, TargetUsers, BudgetMin, BudgetMax, DeadlineDays, CreatedAt, IsDeleted, IsClosed, Status)
    VALUES (@customer, @law,
        N'ليس لدينا موقع، والعملاء يسألون عن مجالات عملنا وساعات الدوام عبر الهاتف.',
        N'ليس لدينا موقع، والعملاء يسألون عن مجالات عملنا وساعات الدوام عبر الهاتف.',
        N'أفراد وشركات صغيرة يبحثون عن محامٍ في رام الله.',
        250, 400, 20, DATEADD(hour, -6, @now), 0, 0, N'Approved');
    DECLARE @lawId int = SCOPE_IDENTITY();
    INSERT AcceptanceCriteria (PostId, SortOrder, Text) VALUES
     (@lawId, 1, N'يعرض الموقع مجالات العمل وساعات الدوام بالعربية والإنجليزية.'),
     (@lawId, 2, N'يصل كل طلب استشارة من النموذج إلى بريد المكتب خلال دقيقة.'),
     (@lawId, 3, N'تفتح الصفحة في أقل من ثانيتين على الهاتف.');
END

-- 4. An Arabic engagement completed with reviews (Hala) -------------------------------------

DECLARE @bakery nvarchar(120) = N'صفحة قائمة طعام لمخبز مناقيش في نابلس';
IF NOT EXISTS (SELECT 1 FROM Posts WHERE Title = @bakery AND UserId = @customer)
BEGIN
    DECLARE @b0 datetime2 = DATEADD(day, -20, @now);
    INSERT Posts (UserId, Title, Content, ProblemStatement, TargetUsers, BudgetMin, BudgetMax, DeadlineDays, CreatedAt, CompletedAt, IsDeleted, IsClosed, Status)
    VALUES (@customer, @bakery,
        N'الزبائن يسألون عن الأسعار والأصناف عبر واتساب طوال الصباح. نريد صفحة واحدة واضحة.',
        N'الزبائن يسألون عن الأسعار والأصناف عبر واتساب طوال الصباح. نريد صفحة واحدة واضحة.',
        N'زبائن المخبز في نابلس، وصاحب المخبز.',
        150, 250, 7, @b0, DATEADD(day, -12, @now), 0, 1, N'Approved');
    DECLARE @bakeryId int = SCOPE_IDENTITY();

    INSERT AcceptanceCriteria (PostId, SortOrder, Text) VALUES
     (@bakeryId, 1, N'تعرض الصفحة كل الأصناف بأسعارها على الهاتف.'),
     (@bakeryId, 2, N'يستطيع صاحب المخبز تغيير السعر دون مبرمج.'),
     (@bakeryId, 3, N'زر واتساب يفتح محادثة مع المخبز مباشرة.');

    INSERT PostApplications (PostId, ProgrammerId, Proposal, Price, DurationDays, Status, CreatedAt)
    VALUES (@bakeryId, @hala, N'سأبني صفحة خفيفة بالعربية مع لوحة بسيطة لتعديل الأسعار وزر واتساب، وأسلّمها خلال أسبوع.', 200, 7, N'Accepted', DATEADD(day, 1, @b0));
    DECLARE @bakeryApp int = SCOPE_IDENTITY();
    INSERT ApplicationCriterionResponses (ApplicationId, CriterionId, Response)
    SELECT @bakeryApp, Id, N'WillMeet' FROM AcceptanceCriteria WHERE PostId = @bakeryId;

    DECLARE @bs datetime2 = DATEADD(day, -18, @now), @bd datetime2 = DATEADD(day, -13, @now), @bc datetime2 = DATEADD(day, -12, @now);
    INSERT Engagements (PostId, ApplicationId, CustomerId, ProgrammerId, ProjectTitle, AgreedAmount, DurationDays, DeadlineAt, Status, RevisionsUsed, CriteriaTotal, CriteriaMet, CreatedAt, UpdatedAt, CompletedAt)
    VALUES (@bakeryId, @bakeryApp, @customer, @hala, @bakery, 200, 7, DATEADD(day, 7, @bs), N'Completed', 0, 3, 3, @bs, @bc, @bc);
    DECLARE @bakeryEng int = SCOPE_IDENTITY();

    INSERT EngagementCriteria (EngagementId, SortOrder, Text, Status, Waived, AcceptedAt)
    SELECT @bakeryEng, SortOrder, Text, N'Accepted', 0, @bc FROM AcceptanceCriteria WHERE PostId = @bakeryId;

    INSERT EngagementDeliveries (EngagementId, Round, Note, CreatedAt, ReviewedAt)
    VALUES (@bakeryEng, 1, N'الصفحة تعمل على الرابط التجريبي، ولوحة الأسعار في /admin مع شرح قصير.', @bd, @bc);
    DECLARE @bakeryDelivery int = SCOPE_IDENTITY();
    INSERT EngagementDeliveryItems (DeliveryId, CriterionId, Claim, Evidence, Decision, Waived)
    SELECT @bakeryDelivery, c.Id, N'Met',
        CASE c.SortOrder WHEN 1 THEN N'https://bakery-demo.example.test' WHEN 2 THEN N'https://bakery-demo.example.test/admin (فيديو قصير في الملاحظة)' ELSE N'الزر أسفل الصفحة يفتح واتساب برقم المخبز.' END,
        N'Accept', 0
    FROM EngagementCriteria c WHERE c.EngagementId = @bakeryEng;

    INSERT EngagementEvents (EngagementId, ActorId, Type, Message, CreatedAt) VALUES
     (@bakeryEng, @customer, N'Started', N'Application accepted and work started. Agreed amount $200, due in 7 days.', @bs),
     (@bakeryEng, @hala, N'Delivered', N'Delivery 1 submitted: 3 of 3 requirements marked met.', @bd),
     (@bakeryEng, @customer, N'Completed', N'All requirements accepted. Engagement completed: criteria met 3/3.', @bc),
     (@bakeryEng, @customer, N'Reviewed', N'The customer left a review.', DATEADD(hour, 2, @bc)),
     (@bakeryEng, @hala, N'Reviewed', N'The programmer left a review.', DATEADD(hour, 5, @bc));

    INSERT EngagementReviews (EngagementId, ReviewerId, RevieweeId, Rating, Comment, CreatedAt) VALUES
     (@bakeryEng, @customer, @hala, 5, N'سلّمت كل المتطلبات قبل الموعد، وشرحت لي طريقة تعديل الأسعار بوضوح.', DATEADD(hour, 2, @bc)),
     (@bakeryEng, @hala, @customer, 5, N'متطلبات واضحة وردود سريعة على كل سؤال.', DATEADD(hour, 5, @bc));
END

-- 5. Project domains and programmer specialties (P12) ------------------------------------------
-- Every project gets the domain that fits its brief; two Embedded projects show the third domain.

DECLARE @domains TABLE (Title nvarchar(120), Domain nvarchar(20));
INSERT @domains VALUES
 (N'Appointment booking site for a salon in Nablus', N'Web'),
 (N'Online ordering for a falafel shop in Ramallah', N'Web'),
 (N'Loyalty card page for a coffee kiosk', N'Web'),
 (N'Booking and reminders website for a physiotherapy clinic with three branches across Nablus, Ramallah and Jenin', N'Web'),
 (N'Price list page for a car wash', N'Web'),
 (N'Menu and table QR codes for a small cafe', N'Web'),
 (N'Booking app for a dental clinic in Nablus', N'Mobile'),
 (N'Stock tracker for a family pharmacy', N'Mobile'),
 (N'Website for a carpentry workshop in Jenin', N'Web'),
 (N'Menu and ordering page for a juice bar', N'Web'),
 (N'Season price list and wholesale requests for an olive oil cooperative in the hills near Nablus', N'Web'),
 (N'Stock sheet for a family bakery', N'Other'),
 (N'تطبيق حجز مواعيد لصالون حلاقة في الخليل', N'Mobile'),
 (N'موقع تعريفي لمكتب محاماة في رام الله', N'Web'),
 (N'صفحة قائمة طعام لمخبز مناقيش في نابلس', N'Web');
UPDATE p SET Domain = d.Domain
FROM Posts p JOIN @domains d ON d.Title = p.Title
WHERE p.UserId = @customer AND (p.Domain IS NULL OR p.Domain = N'Other') AND d.Domain <> N'Other';

DECLARE @fridge nvarchar(120) = N'Temperature alarm for the cold room of a dairy shop';
IF NOT EXISTS (SELECT 1 FROM Posts WHERE Title = @fridge AND UserId = @customer)
BEGIN
    DECLARE @f0 datetime2 = DATEADD(day, -2, @now);
    INSERT Posts (UserId, Title, Content, ProblemStatement, TargetUsers, BudgetMin, BudgetMax, DeadlineDays, CreatedAt, IsDeleted, IsClosed, Status, Domain)
    VALUES (@customer, @fridge,
        N'Last summer the cold room warmed up overnight and we threw away a week of cheese and labneh. Nobody knew until the morning.',
        N'Last summer the cold room warmed up overnight and we threw away a week of cheese and labneh. Nobody knew until the morning.',
        N'The shop owner and one night worker, on their phones.',
        250, 450, 25, @f0, 0, 0, N'Approved', N'Embedded');
    DECLARE @fridgeId int = SCOPE_IDENTITY();
    INSERT AcceptanceCriteria (PostId, SortOrder, Text) VALUES
     (@fridgeId, 1, N'A small device in the cold room reads the temperature every minute.'),
     (@fridgeId, 2, N'The owner gets an SMS within 2 minutes when it stays above 6 °C for 10 minutes.'),
     (@fridgeId, 3, N'The device keeps working and sends the alarm after a power cut of up to 4 hours.'),
     (@fridgeId, 4, N'A screen on the device shows the current temperature in large numbers.');

    INSERT PostApplications (PostId, ProgrammerId, Proposal, Price, DurationDays, Status, CreatedAt) VALUES
     (@fridgeId, @hala, N'I will use an ESP32 with a waterproof sensor, a small battery for power cuts and an SMS module, and test the alarm in a fridge before delivery.', 390, 20, N'Pending', DATEADD(hour, 20, @f0));
    INSERT ApplicationCriterionResponses (ApplicationId, CriterionId, Response, Note)
    SELECT a.Id, c.Id,
        CASE WHEN c.SortOrder = 3 THEN N'ProposeChange' ELSE N'WillMeet' END,
        CASE WHEN c.SortOrder = 3 THEN N'A battery for 4 hours fits; I suggest 2 hours to keep the cost under your budget.' END
    FROM PostApplications a JOIN AcceptanceCriteria c ON c.PostId = a.PostId
    WHERE a.PostId = @fridgeId;
END

DECLARE @tank nvarchar(120) = N'Water tank level display for a family building';
IF NOT EXISTS (SELECT 1 FROM Posts WHERE Title = @tank AND UserId = @customer)
BEGIN
    INSERT Posts (UserId, Title, Content, ProblemStatement, TargetUsers, BudgetMin, BudgetMax, DeadlineDays, CreatedAt, IsDeleted, IsClosed, Status, Domain)
    VALUES (@customer, @tank,
        N'We find out the rooftop tanks are empty only when the taps stop. Climbing up to check every day is not safe for my parents.',
        N'We find out the rooftop tanks are empty only when the taps stop. Climbing up to check every day is not safe for my parents.',
        N'Three families in one building, including older parents.',
        150, 300, 20, DATEADD(hour, -10, @now), 0, 0, N'Approved', N'Embedded');
    DECLARE @tankId int = SCOPE_IDENTITY();
    INSERT AcceptanceCriteria (PostId, SortOrder, Text) VALUES
     (@tankId, 1, N'A display by the main door shows the level of each tank as a percentage.'),
     (@tankId, 2, N'A light turns red when a tank is below 20 percent.'),
     (@tankId, 3, N'The sensors on the roof keep working in rain and summer heat.');
END

-- Specialties: Yousef builds web and phone apps; Hala builds websites and small devices.
UPDATE ProgrammerProfiles SET Domains = N'Web,Mobile' WHERE UserId = @yousef AND Domains IS NULL;
UPDATE ProgrammerProfiles SET Domains = N'Web,Embedded' WHERE UserId = @hala AND Domains IS NULL;

-- 6. Names for the older synthetic programmers, so lists of people read like a real community.
UPDATE ProgrammerProfiles SET Nickname = N'Karim Builds' WHERE Nickname = N'M27c Synthetic';
UPDATE ProgrammerProfiles SET Nickname = N'Dana Apps' WHERE Nickname = N'm212_programmer';

COMMIT TRANSACTION;

SELECT
    (SELECT COUNT(*) FROM Posts) AS Posts,
    (SELECT COUNT(*) FROM AcceptanceCriteria) AS Requirements,
    (SELECT COUNT(*) FROM PostApplications) AS Applications,
    (SELECT COUNT(*) FROM Engagements) AS Engagements,
    (SELECT COUNT(*) FROM EngagementDeliveries) AS Deliveries,
    (SELECT COUNT(*) FROM EngagementReviews) AS Reviews,
    (SELECT COUNT(*) FROM EngagementMessages) AS Messages;
