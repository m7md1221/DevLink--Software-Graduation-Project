using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace DataBase.Models
{
    public static class EngagementStatuses
    {
        public const string Active = "Active";
        public const string Delivered = "Delivered";
        public const string Completed = "Completed";
        public const string Cancelled = "Cancelled";
    }

    public static class EngagementCriterionStatuses
    {
        public const string Open = "Open";
        public const string InReview = "InReview";
        public const string NeedsRevision = "NeedsRevision";
        public const string Accepted = "Accepted";
        // Taken out by an accepted scope change; kept so the earlier version can still be read.
        public const string Removed = "Removed";
    }

    public static class DeliveryClaims
    {
        public const string Met = "Met";
        public const string NotMet = "NotMet";
        public static readonly string[] All = { Met, NotMet };
    }

    public static class ReviewDecisions
    {
        public const string Accept = "Accept";
        public const string Revise = "Revise";
        public static readonly string[] All = { Accept, Revise };
    }

    /// <summary>The agreement made when a customer accepts an application. Amount, deadline and criteria are copied and never change.</summary>
    public class Engagement
    {
        [Key]
        public int Id { get; set; }

        public int PostId { get; set; }

        [ForeignKey(nameof(PostId))]
        public Post? Post { get; set; }

        public int ApplicationId { get; set; }

        [ForeignKey(nameof(ApplicationId))]
        public PostApplication? Application { get; set; }

        public int CustomerId { get; set; }

        public int ProgrammerId { get; set; }

        [Required]
        [MaxLength(120)]
        public string ProjectTitle { get; set; } = "";

        [Column(TypeName = "decimal(12,2)")]
        public decimal? AgreedAmount { get; set; }

        public int? DurationDays { get; set; }

        public DateTime? DeadlineAt { get; set; }

        [Required]
        [MaxLength(20)]
        public string Status { get; set; } = EngagementStatuses.Active;

        public int RevisionsUsed { get; set; }

        public int CriteriaTotal { get; set; }

        public int? CriteriaMet { get; set; }

        public int? CancellationRequestedBy { get; set; }

        [MaxLength(500)]
        public string? CancellationReason { get; set; }

        public DateTime? CancellationRequestedAt { get; set; }

        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

        public DateTime? UpdatedAt { get; set; }

        public DateTime? CompletedAt { get; set; }

        public DateTime? CancelledAt { get; set; }

        // Set when the customer keeps this project off the programmer's portfolio; the programmer's own entry is kept.
        public DateTime? PortfolioHiddenAt { get; set; }

        // Two requests that read the same version cannot both change the engagement.
        [Timestamp]
        public byte[] RowVersion { get; set; } = Array.Empty<byte>();

        public ICollection<EngagementCriterion> Criteria { get; set; } = new List<EngagementCriterion>();
        public ICollection<EngagementDelivery> Deliveries { get; set; } = new List<EngagementDelivery>();
        public ICollection<EngagementEvent> Events { get; set; } = new List<EngagementEvent>();
        public ICollection<EngagementReview> Reviews { get; set; } = new List<EngagementReview>();
        public ICollection<EngagementMessage> Messages { get; set; } = new List<EngagementMessage>();
        public ICollection<EngagementChangeRequest> ChangeRequests { get; set; } = new List<EngagementChangeRequest>();
    }

    /// <summary>A plain-text message between the two parties of an engagement.</summary>
    public class EngagementMessage
    {
        [Key]
        public int Id { get; set; }

        public int EngagementId { get; set; }

        [ForeignKey(nameof(EngagementId))]
        public Engagement? Engagement { get; set; }

        public int SenderId { get; set; }

        [Required]
        [MaxLength(2000)]
        public string Body { get; set; } = "";

        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    }

    /// <summary>The newest message a party has seen in an engagement. Kept apart from the engagement so reading never changes its row version.</summary>
    public class EngagementMessageRead
    {
        public int EngagementId { get; set; }

        public int UserId { get; set; }

        public int LastReadMessageId { get; set; }

        public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;
    }

    /// <summary>One side's review of a completed engagement, hidden from the other side until both have reviewed or the window ends.</summary>
    public class EngagementReview
    {
        [Key]
        public int Id { get; set; }

        public int EngagementId { get; set; }

        [ForeignKey(nameof(EngagementId))]
        public Engagement? Engagement { get; set; }

        public int ReviewerId { get; set; }

        public int RevieweeId { get; set; }

        public int Rating { get; set; }

        [Required]
        [MaxLength(1000)]
        public string Comment { get; set; } = "";

        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    }

    public class EngagementCriterion
    {
        [Key]
        public int Id { get; set; }

        public int EngagementId { get; set; }

        [ForeignKey(nameof(EngagementId))]
        public Engagement? Engagement { get; set; }

        public int SortOrder { get; set; }

        [Required]
        [MaxLength(300)]
        public string Text { get; set; } = "";

        [Required]
        [MaxLength(20)]
        public string Status { get; set; } = EngagementCriterionStatuses.Open;

        public bool Waived { get; set; }

        public DateTime? AcceptedAt { get; set; }
    }

    public class EngagementDelivery
    {
        [Key]
        public int Id { get; set; }

        public int EngagementId { get; set; }

        [ForeignKey(nameof(EngagementId))]
        public Engagement? Engagement { get; set; }

        public int Round { get; set; }

        [Required]
        [MaxLength(1000)]
        public string Note { get; set; } = "";

        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

        public DateTime? ReviewedAt { get; set; }

        public ICollection<EngagementDeliveryItem> Items { get; set; } = new List<EngagementDeliveryItem>();
    }

    public class EngagementDeliveryItem
    {
        public int DeliveryId { get; set; }

        [ForeignKey(nameof(DeliveryId))]
        public EngagementDelivery? Delivery { get; set; }

        public int CriterionId { get; set; }

        [ForeignKey(nameof(CriterionId))]
        public EngagementCriterion? Criterion { get; set; }

        [Required]
        [MaxLength(10)]
        public string Claim { get; set; } = DeliveryClaims.Met;

        [Required]
        [MaxLength(500)]
        public string Evidence { get; set; } = "";

        [MaxLength(10)]
        public string? Decision { get; set; }

        [MaxLength(500)]
        public string? ReviewNote { get; set; }

        public bool Waived { get; set; }
    }

    public class EngagementEvent
    {
        [Key]
        public int Id { get; set; }

        public int EngagementId { get; set; }

        [ForeignKey(nameof(EngagementId))]
        public Engagement? Engagement { get; set; }

        // Null for events no person caused.
        public int? ActorId { get; set; }

        [Required]
        [MaxLength(40)]
        public string Type { get; set; } = "";

        [Required]
        [MaxLength(500)]
        public string Message { get; set; } = "";

        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    }
    public static class ScopeChangeKinds
    {
        public const string Add = "Add";
        public const string Edit = "Edit";
        public const string Remove = "Remove";
        // Amount or deadline only; no requirement changes.
        public const string Terms = "Terms";
        public static readonly string[] All = { Add, Edit, Remove, Terms };
    }

    public static class ScopeChangeStatuses
    {
        public const string Pending = "Pending";
        public const string Accepted = "Accepted";
        public const string Declined = "Declined";
        public const string Withdrawn = "Withdrawn";
    }

    /// <summary>What an admin did on an engagement (P15): a private note, a message to both parties or a decision (a cancellation is one).</summary>
    public static class AdminEntryKinds
    {
        public const string Note = "Note";
        public const string Message = "Message";
        public const string Decision = "Decision";
    }

    /// <summary>How a dispute was settled. Only a cancellation changes the engagement; the others record what the parties agreed.</summary>
    public static class DecisionKinds
    {
        public const string AgreedWording = "AgreedWording";
        public const string Waiver = "Waiver";
        public const string ScopeChange = "ScopeChange";
        public const string Cancellation = "Cancellation";

        public static readonly string[] All = { AgreedWording, Waiver, ScopeChange, Cancellation };
    }

    /// <summary>
    /// One admin action on an engagement: who, when and what. Read only by admins, so it also holds the private notes.
    /// Rows are never edited or deleted by the app.
    /// </summary>
    public class EngagementAdminEntry
    {
        public int Id { get; set; }

        public int EngagementId { get; set; }

        public int AdminId { get; set; }

        [MaxLength(20)]
        public string Kind { get; set; } = AdminEntryKinds.Note;

        [MaxLength(20)]
        public string? DecisionKind { get; set; }

        /// <summary>The requirement a decision is about, when it is about one.</summary>
        public int? CriterionId { get; set; }

        [MaxLength(2000)]
        public string Text { get; set; } = "";

        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    }

    /// <summary>A proposed change to an engagement's agreed scope; it applies only when the other party accepts it.</summary>
    public class EngagementChangeRequest
    {
        [Key]
        public int Id { get; set; }

        public int EngagementId { get; set; }

        [ForeignKey(nameof(EngagementId))]
        public Engagement? Engagement { get; set; }

        public int RequestedBy { get; set; }

        [Required]
        [MaxLength(10)]
        public string Kind { get; set; } = ScopeChangeKinds.Add;

        // The requirement edited or removed; null for Add and Terms.
        public int? CriterionId { get; set; }

        [MaxLength(300)]
        public string? Text { get; set; }

        // The wording before an edit or removal, so the history reads on its own.
        [MaxLength(300)]
        public string? OldText { get; set; }

        [Column(TypeName = "decimal(12,2)")]
        public decimal? NewAmount { get; set; }

        public int? ExtraDays { get; set; }

        [Required]
        [MaxLength(500)]
        public string Reason { get; set; } = "";

        [Required]
        [MaxLength(12)]
        public string Status { get; set; } = ScopeChangeStatuses.Pending;

        public int? DecidedBy { get; set; }

        // The scope version this change produced, set when accepted.
        public int? ScopeVersion { get; set; }

        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

        public DateTime? DecidedAt { get; set; }
    }
    /// <summary>A completed engagement the programmer chose to show on their profile. Never carries the customer's identity.</summary>
    public class EngagementPortfolioEntry
    {
        [Key]
        public int EngagementId { get; set; }

        [ForeignKey(nameof(EngagementId))]
        public Engagement? Engagement { get; set; }

        public int ProgrammerId { get; set; }

        [MaxLength(300)]
        public string? Note { get; set; }

        public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    }
}
