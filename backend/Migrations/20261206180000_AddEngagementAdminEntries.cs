using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;
using DataBase;

#nullable disable

namespace DotnetAPI.Migrations
{
    /// <summary>
    /// Dispute resolution (P15): one row per admin action on an engagement (private note, message to both parties,
    /// decision, cancellation). Idempotent like the earlier hand-written migrations. Down drops the table only while
    /// it is empty, so no admin record is ever lost.
    /// </summary>
    [DbContext(typeof(AppDbContext))]
    [Migration("20261206180000_AddEngagementAdminEntries")]
    public partial class AddEngagementAdminEntries : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql(@"IF OBJECT_ID(N'dbo.EngagementAdminEntries', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[EngagementAdminEntries] (
        [Id] int NOT NULL IDENTITY,
        [EngagementId] int NOT NULL,
        [AdminId] int NOT NULL,
        [Kind] nvarchar(20) NOT NULL,
        [DecisionKind] nvarchar(20) NULL,
        [CriterionId] int NULL,
        [Text] nvarchar(2000) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        CONSTRAINT [PK_EngagementAdminEntries] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_EngagementAdminEntries_Engagements] FOREIGN KEY ([EngagementId]) REFERENCES [dbo].[Engagements] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_EngagementAdminEntries_Users_Admin] FOREIGN KEY ([AdminId]) REFERENCES [dbo].[Users] ([Id])
    );
END");
            migrationBuilder.Sql(@"IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_EngagementAdminEntries_EngagementId_Id' AND object_id = OBJECT_ID(N'dbo.EngagementAdminEntries'))
    CREATE INDEX [IX_EngagementAdminEntries_EngagementId_Id] ON [dbo].[EngagementAdminEntries] ([EngagementId], [Id]);");
            migrationBuilder.Sql(@"IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_EngagementAdminEntries_AdminId' AND object_id = OBJECT_ID(N'dbo.EngagementAdminEntries'))
    CREATE INDEX [IX_EngagementAdminEntries_AdminId] ON [dbo].[EngagementAdminEntries] ([AdminId]);");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql(@"IF OBJECT_ID(N'dbo.EngagementAdminEntries', N'U') IS NOT NULL
    EXEC(N'IF NOT EXISTS (SELECT 1 FROM [dbo].[EngagementAdminEntries]) DROP TABLE [dbo].[EngagementAdminEntries];');");
        }
    }
}
