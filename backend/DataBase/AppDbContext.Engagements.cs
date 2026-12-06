using DataBase.Models;
using Microsoft.EntityFrameworkCore;

namespace DataBase
{
    public partial class AppDbContext
    {
        public DbSet<Engagement> Engagements { get; set; }
        public DbSet<EngagementCriterion> EngagementCriteria { get; set; }
        public DbSet<EngagementDelivery> EngagementDeliveries { get; set; }
        public DbSet<EngagementDeliveryItem> EngagementDeliveryItems { get; set; }
        public DbSet<EngagementEvent> EngagementEvents { get; set; }
        public DbSet<EngagementReview> EngagementReviews { get; set; }
        public DbSet<EngagementMessage> EngagementMessages { get; set; }
        public DbSet<EngagementMessageRead> EngagementMessageReads { get; set; }
        public DbSet<EngagementChangeRequest> EngagementChangeRequests { get; set; }
        public DbSet<EngagementPortfolioEntry> EngagementPortfolioEntries { get; set; }
        public DbSet<EngagementAdminEntry> EngagementAdminEntries { get; set; }

        private static void ConfigureEngagements(ModelBuilder modelBuilder)
        {
            var engagement = modelBuilder.Entity<Engagement>();
            engagement.ToTable("Engagements");
            engagement.HasIndex(e => e.PostId).IsUnique();
            engagement.HasIndex(e => e.ApplicationId).IsUnique();
            engagement.HasIndex(e => e.CustomerId);
            engagement.HasIndex(e => e.ProgrammerId);
            engagement.HasOne(e => e.Post).WithMany().HasForeignKey(e => e.PostId)
                .OnDelete(DeleteBehavior.Cascade).HasConstraintName("FK_Engagements_Posts");
            // No cascade on the rest: SQL Server allows one cascade path, and a user delete removes engagements first.
            engagement.HasOne(e => e.Application).WithMany().HasForeignKey(e => e.ApplicationId)
                .OnDelete(DeleteBehavior.NoAction).HasConstraintName("FK_Engagements_PostApplications");
            engagement.HasOne<User>().WithMany().HasForeignKey(e => e.CustomerId)
                .OnDelete(DeleteBehavior.NoAction).HasConstraintName("FK_Engagements_Users_Customer");
            engagement.HasOne<User>().WithMany().HasForeignKey(e => e.ProgrammerId)
                .OnDelete(DeleteBehavior.NoAction).HasConstraintName("FK_Engagements_Users_Programmer");

            var criterion = modelBuilder.Entity<EngagementCriterion>();
            criterion.ToTable("EngagementCriteria");
            criterion.HasIndex(c => new { c.EngagementId, c.SortOrder }).IsUnique();
            criterion.HasOne(c => c.Engagement).WithMany(e => e.Criteria).HasForeignKey(c => c.EngagementId)
                .OnDelete(DeleteBehavior.Cascade).HasConstraintName("FK_EngagementCriteria_Engagements");

            var delivery = modelBuilder.Entity<EngagementDelivery>();
            delivery.ToTable("EngagementDeliveries");
            delivery.HasIndex(d => new { d.EngagementId, d.Round }).IsUnique();
            delivery.HasOne(d => d.Engagement).WithMany(e => e.Deliveries).HasForeignKey(d => d.EngagementId)
                .OnDelete(DeleteBehavior.Cascade).HasConstraintName("FK_EngagementDeliveries_Engagements");

            var item = modelBuilder.Entity<EngagementDeliveryItem>();
            item.ToTable("EngagementDeliveryItems");
            item.HasKey(i => new { i.DeliveryId, i.CriterionId });
            item.HasIndex(i => i.CriterionId);
            item.HasOne(i => i.Delivery).WithMany(d => d.Items).HasForeignKey(i => i.DeliveryId)
                .OnDelete(DeleteBehavior.Cascade).HasConstraintName("FK_EngagementDeliveryItems_EngagementDeliveries");
            item.HasOne(i => i.Criterion).WithMany().HasForeignKey(i => i.CriterionId)
                .OnDelete(DeleteBehavior.NoAction).HasConstraintName("FK_EngagementDeliveryItems_EngagementCriteria");

            var evt = modelBuilder.Entity<EngagementEvent>();
            evt.ToTable("EngagementEvents");
            evt.HasIndex(e => e.EngagementId);
            evt.HasOne(e => e.Engagement).WithMany(e => e.Events).HasForeignKey(e => e.EngagementId)
                .OnDelete(DeleteBehavior.Cascade).HasConstraintName("FK_EngagementEvents_Engagements");

            var review = modelBuilder.Entity<EngagementReview>();
            review.ToTable("EngagementReviews");
            review.HasIndex(r => new { r.EngagementId, r.ReviewerId }).IsUnique();
            review.HasIndex(r => r.RevieweeId);
            review.HasOne(r => r.Engagement).WithMany(e => e.Reviews).HasForeignKey(r => r.EngagementId)
                .OnDelete(DeleteBehavior.Cascade).HasConstraintName("FK_EngagementReviews_Engagements");
            review.HasOne<User>().WithMany().HasForeignKey(r => r.ReviewerId)
                .OnDelete(DeleteBehavior.NoAction).HasConstraintName("FK_EngagementReviews_Users_Reviewer");
            review.HasOne<User>().WithMany().HasForeignKey(r => r.RevieweeId)
                .OnDelete(DeleteBehavior.NoAction).HasConstraintName("FK_EngagementReviews_Users_Reviewee");

            var message = modelBuilder.Entity<EngagementMessage>();
            message.ToTable("EngagementMessages");
            message.HasIndex(m => new { m.EngagementId, m.Id });
            message.HasOne(m => m.Engagement).WithMany(e => e.Messages).HasForeignKey(m => m.EngagementId)
                .OnDelete(DeleteBehavior.Cascade).HasConstraintName("FK_EngagementMessages_Engagements");
            message.HasOne<User>().WithMany().HasForeignKey(m => m.SenderId)
                .OnDelete(DeleteBehavior.NoAction).HasConstraintName("FK_EngagementMessages_Users_Sender");

            var read = modelBuilder.Entity<EngagementMessageRead>();
            read.ToTable("EngagementMessageReads");
            read.HasKey(r => new { r.EngagementId, r.UserId });
            read.HasOne<Engagement>().WithMany().HasForeignKey(r => r.EngagementId)
                .OnDelete(DeleteBehavior.Cascade).HasConstraintName("FK_EngagementMessageReads_Engagements");
            read.HasOne<User>().WithMany().HasForeignKey(r => r.UserId)
                .OnDelete(DeleteBehavior.NoAction).HasConstraintName("FK_EngagementMessageReads_Users");

            var change = modelBuilder.Entity<EngagementChangeRequest>();
            change.ToTable("EngagementChangeRequests");
            change.HasIndex(c => new { c.EngagementId, c.Status });
            change.HasOne(c => c.Engagement).WithMany(e => e.ChangeRequests).HasForeignKey(c => c.EngagementId)
                .OnDelete(DeleteBehavior.Cascade).HasConstraintName("FK_EngagementChangeRequests_Engagements");
            change.HasOne<User>().WithMany().HasForeignKey(c => c.RequestedBy)
                .OnDelete(DeleteBehavior.NoAction).HasConstraintName("FK_EngagementChangeRequests_Users_Requester");

            var portfolio = modelBuilder.Entity<EngagementPortfolioEntry>();
            portfolio.ToTable("EngagementPortfolioEntries");
            portfolio.HasIndex(p => p.ProgrammerId);
            portfolio.HasOne(p => p.Engagement).WithMany().HasForeignKey(p => p.EngagementId)
                .OnDelete(DeleteBehavior.Cascade).HasConstraintName("FK_EngagementPortfolioEntries_Engagements");
            portfolio.HasOne<User>().WithMany().HasForeignKey(p => p.ProgrammerId)
                .OnDelete(DeleteBehavior.NoAction).HasConstraintName("FK_EngagementPortfolioEntries_Users");

            var adminEntry = modelBuilder.Entity<EngagementAdminEntry>();
            adminEntry.ToTable("EngagementAdminEntries");
            adminEntry.HasIndex(a => new { a.EngagementId, a.Id });
            adminEntry.HasOne<Engagement>().WithMany().HasForeignKey(a => a.EngagementId)
                .OnDelete(DeleteBehavior.Cascade).HasConstraintName("FK_EngagementAdminEntries_Engagements");
            adminEntry.HasOne<User>().WithMany().HasForeignKey(a => a.AdminId)
                .OnDelete(DeleteBehavior.NoAction).HasConstraintName("FK_EngagementAdminEntries_Users_Admin");
        }
    }
}
