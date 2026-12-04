using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace DotnetAPI.Migrations
{
    /// <summary>
    /// Verified portfolio: completed engagements a programmer opted to show on their profile.
    /// Idempotent like the earlier engagement migrations.
    /// </summary>
    public partial class AddEngagementPortfolio : Migration
    {
        private static readonly (string Name, string Type, bool Null)[] Columns =
        {
            ("EngagementId", "int", false), ("ProgrammerId", "int", false),
            ("Note", "nvarchar(300)", true), ("CreatedAt", "datetime2", false),
        };

        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            AddEngagements.Table(migrationBuilder, "EngagementPortfolioEntries", Columns, "PRIMARY KEY ([EngagementId])", identity: false);
            AddEngagements.ForeignKey(migrationBuilder, "EngagementPortfolioEntries", "FK_EngagementPortfolioEntries_Engagements", "EngagementId", "Engagements", cascade: true);
            AddEngagements.ForeignKey(migrationBuilder, "EngagementPortfolioEntries", "FK_EngagementPortfolioEntries_Users", "ProgrammerId", "Users", cascade: false);
            AddEngagements.Index(migrationBuilder, "EngagementPortfolioEntries", "IX_EngagementPortfolioEntries_ProgrammerId", "[ProgrammerId]", unique: false);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql("IF OBJECT_ID(N'dbo.EngagementPortfolioEntries', N'U') IS NOT NULL DROP TABLE [dbo].[EngagementPortfolioEntries];");
        }
    }
}
