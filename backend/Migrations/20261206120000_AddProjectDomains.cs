using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;
using DataBase;

#nullable disable

namespace DotnetAPI.Migrations
{
    /// <summary>
    /// Project domains (P12): Posts.Domain for projects and ProgrammerProfiles.Domains for specialties.
    /// Idempotent like the earlier hand-written migrations. Existing projects get "Other" so every project has a
    /// domain; social posts stay null. Down keeps a column while it holds anything that was chosen by a person.
    /// </summary>
    [DbContext(typeof(AppDbContext))]
    [Migration("20261206120000_AddProjectDomains")]
    public partial class AddProjectDomains : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql("IF COL_LENGTH(N'dbo.Posts', N'Domain') IS NULL ALTER TABLE [dbo].[Posts] ADD [Domain] nvarchar(20) NULL;");
            migrationBuilder.Sql("IF COL_LENGTH(N'dbo.ProgrammerProfiles', N'Domains') IS NULL ALTER TABLE [dbo].[ProgrammerProfiles] ADD [Domains] nvarchar(60) NULL;");
            // A separate batch: the column above must exist before this statement is compiled.
            migrationBuilder.Sql("EXEC(N'UPDATE [dbo].[Posts] SET [Domain] = N''Other'' WHERE [Title] IS NOT NULL AND [Domain] IS NULL;');");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql(@"IF COL_LENGTH(N'dbo.Posts', N'Domain') IS NOT NULL
    EXEC(N'IF NOT EXISTS (SELECT 1 FROM [dbo].[Posts] WHERE [Domain] IS NOT NULL AND [Domain] <> N''Other'') ALTER TABLE [dbo].[Posts] DROP COLUMN [Domain];');");
            migrationBuilder.Sql(@"IF COL_LENGTH(N'dbo.ProgrammerProfiles', N'Domains') IS NOT NULL
    EXEC(N'IF NOT EXISTS (SELECT 1 FROM [dbo].[ProgrammerProfiles] WHERE [Domains] IS NOT NULL) ALTER TABLE [dbo].[ProgrammerProfiles] DROP COLUMN [Domains];');");
        }
    }
}
