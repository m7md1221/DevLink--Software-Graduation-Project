using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace DotnetAPI.Migrations
{
    /// <summary>
    /// Double-blind engagement reviews: one row per side, unique per (engagement, reviewer).
    /// Idempotent like the earlier migrations: each object is created only when missing, and an
    /// existing one with a different definition stops the migration.
    /// </summary>
    public partial class AddEngagementReviews : Migration
    {
        private static readonly (string Name, string Type, bool Null)[] ReviewColumns =
        {
            ("Id", "int", false), ("EngagementId", "int", false), ("ReviewerId", "int", false), ("RevieweeId", "int", false),
            ("Rating", "int", false), ("Comment", "nvarchar(1000)", false), ("CreatedAt", "datetime2", false),
        };

        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            AddEngagements.Table(migrationBuilder, "EngagementReviews", ReviewColumns, "PRIMARY KEY ([Id])", identity: true);
            AddEngagements.ForeignKey(migrationBuilder, "EngagementReviews", "FK_EngagementReviews_Engagements", "EngagementId", "Engagements", cascade: true);
            AddEngagements.ForeignKey(migrationBuilder, "EngagementReviews", "FK_EngagementReviews_Users_Reviewer", "ReviewerId", "Users", cascade: false);
            AddEngagements.ForeignKey(migrationBuilder, "EngagementReviews", "FK_EngagementReviews_Users_Reviewee", "RevieweeId", "Users", cascade: false);
            AddEngagements.Index(migrationBuilder, "EngagementReviews", "IX_EngagementReviews_EngagementId_ReviewerId", "[EngagementId], [ReviewerId]", unique: true);
            AddEngagements.Index(migrationBuilder, "EngagementReviews", "IX_EngagementReviews_RevieweeId", "[RevieweeId]", unique: false);
            AddEngagements.Index(migrationBuilder, "EngagementReviews", "IX_EngagementReviews_ReviewerId", "[ReviewerId]", unique: false);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql("IF OBJECT_ID(N'dbo.EngagementReviews', N'U') IS NOT NULL DROP TABLE [dbo].[EngagementReviews];");
        }
    }
}
