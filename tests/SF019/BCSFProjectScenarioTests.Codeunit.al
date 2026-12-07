#if BCSFTESTS
namespace BCScenarioFactory.Projects.Tests;

using BCScenarioFactory.Projects;

/// <summary>SF-065: scenario matrix of the company projects (pure rules, no company data). Not executed locally (no BC test run available).</summary>
codeunit 90703 "BCSF Project Scenario Tests"
{
  Subtype = Test;

  [Test]
  procedure CompletedScenariosAreProfitableAndLossMaking()
  var
    Catalog: Codeunit "BCSF Project Catalog";
  begin
    // Revenue is the full contract, cost the actual hours: both in percent of the planned cost.
    if Catalog.PricePercent(3) <= Catalog.UsagePercent(3) then
      Error('The profitable project must earn more than its actual cost.');
    if Catalog.PricePercent(5) >= Catalog.UsagePercent(5) then
      Error('The loss project must cost more than it earns.');
    if (Catalog.InvoicedPercent(3) <> 100) or (Catalog.InvoicedPercent(5) <> 100) then
      Error('Completed projects must be fully invoiced.');
  end;

  [Test]
  procedure SmallPackageContainsHealthyAndCriticalProject()
  var
    Catalog: Codeunit "BCSF Project Catalog";
  begin
    if (Catalog.Scenario(1) <> 1) or (Catalog.Scenario(2) <> 2) then
      Error('The small package must contain a running and a critical project.');
    if (Catalog.UsagePercent(2) <= 100) or (Catalog.PricePercent(2) >= 100) then
      Error('The critical project needs a cost overrun and a negative planned margin.');
  end;

  [Test]
  procedure OnlyInternalProjectHasNoRevenue()
  var
    Catalog: Codeunit "BCSF Project Catalog";
    Scenario: Integer;
  begin
    for Scenario := 1 to Catalog.ProjectsPerIndustry() do
      if (Catalog.PricePercent(Scenario) = 0) <> (Scenario = 8) then
        Error('Only the internal project may have no sales price (scenario %1).', Scenario);
  end;

  [Test]
  procedure SoftwareProjectsHaveNoMaterial()
  var
    Catalog: Codeunit "BCSF Project Catalog";
  begin
    // Wholesale 2 is the ERP introduction, e-commerce 1 and 3 are web shop and app.
    if Catalog.HasMaterial('WHOLESALE', 2) or Catalog.HasMaterial('ECOMMERCE', 1) or Catalog.HasMaterial('ECOMMERCE', 3) then
      Error('Software projects must not purchase material.');
    if not Catalog.HasMaterial('WHOLESALE', 1) then
      Error('The warehouse building needs material.');
  end;

  [Test]
  procedure EveryScenarioHasDefinitionAndVaryingLead()
  var
    Catalog: Codeunit "BCSF Project Catalog";
    Leads: List of [Integer];
    ProjectKey: Integer;
  begin
    for ProjectKey := 1 to Catalog.ProjectsPerIndustry() do begin
      if (Catalog.Definition('WHOLESALE', ProjectKey, true) = '') or (Catalog.Definition('ECOMMERCE', ProjectKey, false) = '') then
        Error('Project definition %1 is missing.', ProjectKey);
      if Leads.Contains(Catalog.LeadRole(ProjectKey)) then
        Error('The project lead repeats at key %1.', ProjectKey);
      Leads.Add(Catalog.LeadRole(ProjectKey));
    end;
  end;
}
#endif
