using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;
using DataBase;

#nullable disable

namespace DotnetAPI.Migrations
{
    /// <summary>
    /// The customer's say over the verified portfolio: one nullable column on Engagements.
    /// Idempotent like the earlier engagement migrations; Down keeps the column if any customer used it.
    /// </summary>
    [DbContext(typeof(AppDbContext))]
    [Migration("20261205120000_AddPortfolioHiddenByCustomer")]
    public partial class AddPortfolioHiddenByCustomer : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql("IF COL_LENGTH(N'dbo.Engagements', N'PortfolioHiddenAt') IS NULL ALTER TABLE [dbo].[Engagements] ADD [PortfolioHiddenAt] datetime2 NULL;");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql(@"IF COL_LENGTH(N'dbo.Engagements', N'PortfolioHiddenAt') IS NOT NULL
    EXEC(N'IF NOT EXISTS (SELECT 1 FROM [dbo].[Engagements] WHERE [PortfolioHiddenAt] IS NOT NULL) ALTER TABLE [dbo].[Engagements] DROP COLUMN [PortfolioHiddenAt];');");
        }
    }
}
