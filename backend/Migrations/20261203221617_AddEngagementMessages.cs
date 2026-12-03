using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace DotnetAPI.Migrations
{
    /// <summary>
    /// One message thread per engagement, plus each party's read marker (kept apart from the
    /// engagement so reading never changes its row version). Idempotent like the earlier migrations.
    /// </summary>
    public partial class AddEngagementMessages : Migration
    {
        private static readonly (string Name, string Type, bool Null)[] MessageColumns =
        {
            ("Id", "int", false), ("EngagementId", "int", false), ("SenderId", "int", false),
            ("Body", "nvarchar(2000)", false), ("CreatedAt", "datetime2", false),
        };

        private static readonly (string Name, string Type, bool Null)[] ReadColumns =
        {
            ("EngagementId", "int", false), ("UserId", "int", false), ("LastReadMessageId", "int", false), ("UpdatedAt", "datetime2", false),
        };

        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            AddEngagements.Table(migrationBuilder, "EngagementMessages", MessageColumns, "PRIMARY KEY ([Id])", identity: true);
            AddEngagements.Table(migrationBuilder, "EngagementMessageReads", ReadColumns, "PRIMARY KEY ([EngagementId], [UserId])", identity: false);
            AddEngagements.ForeignKey(migrationBuilder, "EngagementMessages", "FK_EngagementMessages_Engagements", "EngagementId", "Engagements", cascade: true);
            AddEngagements.ForeignKey(migrationBuilder, "EngagementMessages", "FK_EngagementMessages_Users_Sender", "SenderId", "Users", cascade: false);
            AddEngagements.ForeignKey(migrationBuilder, "EngagementMessageReads", "FK_EngagementMessageReads_Engagements", "EngagementId", "Engagements", cascade: true);
            AddEngagements.ForeignKey(migrationBuilder, "EngagementMessageReads", "FK_EngagementMessageReads_Users", "UserId", "Users", cascade: false);
            AddEngagements.Index(migrationBuilder, "EngagementMessages", "IX_EngagementMessages_EngagementId_Id", "[EngagementId], [Id]", unique: false);
            AddEngagements.Index(migrationBuilder, "EngagementMessages", "IX_EngagementMessages_SenderId", "[SenderId]", unique: false);
            AddEngagements.Index(migrationBuilder, "EngagementMessageReads", "IX_EngagementMessageReads_UserId", "[UserId]", unique: false);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            foreach (var table in new[] { "EngagementMessageReads", "EngagementMessages" })
                migrationBuilder.Sql($"IF OBJECT_ID(N'dbo.{table}', N'U') IS NOT NULL DROP TABLE [dbo].[{table}];");
        }
    }
}
