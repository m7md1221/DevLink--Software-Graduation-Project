using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace DotnetAPI.Migrations
{
    /// <summary>
    /// Scope change requests: a proposed change to an engagement's requirements, amount or deadline,
    /// applied only when the other party accepts. Idempotent like the earlier engagement migrations.
    /// </summary>
    public partial class AddEngagementChangeRequests : Migration
    {
        private static readonly (string Name, string Type, bool Null)[] Columns =
        {
            ("Id", "int", false), ("EngagementId", "int", false), ("RequestedBy", "int", false),
            ("Kind", "nvarchar(10)", false), ("CriterionId", "int", true),
            ("Text", "nvarchar(300)", true), ("OldText", "nvarchar(300)", true),
            ("NewAmount", "decimal(12,2)", true), ("ExtraDays", "int", true),
            ("Reason", "nvarchar(500)", false), ("Status", "nvarchar(12)", false),
            ("DecidedBy", "int", true), ("ScopeVersion", "int", true),
            ("CreatedAt", "datetime2", false), ("DecidedAt", "datetime2", true),
        };

        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            AddEngagements.Table(migrationBuilder, "EngagementChangeRequests", Columns, "PRIMARY KEY ([Id])", identity: true);
            AddEngagements.ForeignKey(migrationBuilder, "EngagementChangeRequests", "FK_EngagementChangeRequests_Engagements", "EngagementId", "Engagements", cascade: true);
            AddEngagements.ForeignKey(migrationBuilder, "EngagementChangeRequests", "FK_EngagementChangeRequests_Users_Requester", "RequestedBy", "Users", cascade: false);
            AddEngagements.Index(migrationBuilder, "EngagementChangeRequests", "IX_EngagementChangeRequests_EngagementId_Status", "[EngagementId], [Status]", unique: false);
            AddEngagements.Index(migrationBuilder, "EngagementChangeRequests", "IX_EngagementChangeRequests_RequestedBy", "[RequestedBy]", unique: false);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql("IF OBJECT_ID(N'dbo.EngagementChangeRequests', N'U') IS NOT NULL DROP TABLE [dbo].[EngagementChangeRequests];");
        }
    }
}
