namespace BCScenarioFactory.Core;

using BCScenarioFactory.Assembly;
using BCScenarioFactory.BackgroundProcessing;
using BCScenarioFactory.CRM;
using BCScenarioFactory.DataGeneration;
using BCScenarioFactory.DependencyManager;
using BCScenarioFactory.Finance;
using BCScenarioFactory.FixedAssets;
using BCScenarioFactory.IndustryProfiles;
using BCScenarioFactory.Inventory;
using BCScenarioFactory.Lifecycle;
using BCScenarioFactory.Manufacturing;
using BCScenarioFactory.ModuleRegistry;
using BCScenarioFactory.Monitoring;
using BCScenarioFactory.Planning;
using BCScenarioFactory.Projects;
using BCScenarioFactory.Purchasing;
using BCScenarioFactory.ProcessEngine;
using BCScenarioFactory.Sales;
using BCScenarioFactory.ScenarioManagement;
using BCScenarioFactory.ServiceManagement;
using BCScenarioFactory.SetupManager;
using BCScenarioFactory.Validation;
using BCScenarioFactory.Warehouse;
using System.Environment.Configuration;

permissionset 90105 "BCSF ADMIN"
{
    Assignable = true;
    Caption = 'Scenario Factory Setup Admin';
    Permissions =
    codeunit "BCSF Master Data Source" = X,
    codeunit "BCSF Config Export" = X,
    codeunit "BCSF Payment Processor" = X,
    codeunit "BCSF Credit Memo Processor" = X,
    codeunit "BCSFInventoryMovementProcessor" = X,
    codeunit "BCSF Assembly Processor" = X,
    codeunit "BCSF Project Processor" = X,
    codeunit "BCSF Planning Processor" = X,
    codeunit "BCSF Module Selection" = X,
    codeunit "BCSF Return Processor" = X,
    codeunit "BCSF CRM Processor" = X,
    codeunit "BCSF Asset Processor" = X,
    codeunit "BCSF Warehouse Processor" = X,
    codeunit "BCSF Production Processor" = X,
    codeunit "BCSF Service Processor" = X,
    codeunit "BCSF Purchase Evidence" = X,
    codeunit "BCSF Wholesale Profile" = X,
    codeunit "BCSF Company Initialization" = X,
    codeunit "BCSF Purchase Generator" = X,

    tabledata "BCSF Factory Setup" = RIM,
    table "BCSF Factory Setup" = X,
    page "BCSF Attribute Assignments" = X,
    page "BCSF Factory Setup Card" = X,
    page "User Settings" = X,
    codeunit "BCSF Setup Management" = X,
    codeunit "BCSF Run State Mgt" = X,
    codeunit "BCSF Environment Guard" = X,
    codeunit "BCSF Language Mgt" = X,
    tabledata "BCSF Scenario" = RIMd,
    tabledata "BCSF Removed Template" = Rid,
    table "BCSF Removed Template" = X,
    tabledata "BCSF Scenario Module" = RIMD,
    tabledata "BCSF Data Target" = RIMD,
    tabledata "BCSF Run Header" = Ri,
    tabledata "BCSF Run Snapshot" = Ri,
    table "BCSF Scenario" = X,
    table "BCSF Scenario Module" = X,
    table "BCSF Data Target" = X,
    table "BCSF Run Header" = X,
    table "BCSF Run Snapshot" = X,
    page "BCSF Scenario List" = X,
    page "BCSF Scenario Card" = X,
    page "BCSF Scenario Modules" = X,
    page "BCSF Data Targets" = X,
    page "BCSF Run Card" = X,
    page "BCSF Frozen Targets" = X,
    page "BCSF Frozen Modules" = X,
    codeunit "BCSF Scenario Manager" = X,
    codeunit "BCSF Scenario Policy" = X,
    codeunit "BCSF Snapshot Writer" = X,
    codeunit "BCSF Scenario DB Events" = X,
    codeunit "BCSF Scenario Guard" = X,
    tabledata "BCSF Run Step" = Ri,
    table "BCSF Run Step" = X,
    table "BCSF Generator Registry" = X,
    table "BCSF Dependency" = X,
    table "BCSF Plan Node" = X,
    page "BCSF Plan Preview" = X,
    page "BCSF Saved Run Steps" = X,
    codeunit "BCSF Contract JSON" = X,
    codeunit "BCSF Generator Registry Mgt" = X,
    codeunit "BCSF Customer Probe" = X,
    codeunit "BCSF Vendor Probe" = X,
    codeunit "BCSF Missing Generator" = X,
    codeunit "BCSF Probe Support" = X,
    codeunit "BCSF Contract Self Check" = X,
    codeunit "BCSF Dependency Planner" = X,
    codeunit "BCSF Graph Sorter" = X,
    codeunit "BCSF Plan Writer" = X,
    codeunit "BCSF Graph Self Check" = X,
    codeunit "BCSF Planning Guard" = X,
    table "BCSF Setup Diff" = X,
    codeunit "BCSF Setup Manager" = X,
    page "BCSF Setup Diff Preview" = X,
    codeunit "BCSF Seed Engine" = X,
    codeunit "BCSF Synthetic Rules" = X,
    codeunit "BCSF Finance Setup Check" = X,
    tabledata "BCSF Generated Record" = Ri,
    table "BCSF Generated Record" = X,
    codeunit "BCSF Record Registry" = X,
    codeunit "BCSF Provenance Guard" = X,
    page "BCSF Generated Records" = X,
    tabledata "BCSF Run Execution" = Rim,
    tabledata "BCSF Batch" = Rim,
    table "BCSF Run Execution" = X,
    table "BCSF Batch" = X,
    codeunit "BCSF Queue Dispatcher" = X,
    codeunit "BCSF Batch Worker" = X,
    codeunit "BCSF Batch Runner" = X,
    codeunit "BCSF Execution Rules" = X,
    codeunit "BCSF Queue Failure" = X,
    page "BCSF Batch List" = X,
    page "BCSF Schedule Request" = X,
    tabledata "BCSF Run Control" = Rim,
    tabledata "BCSF Batch Checkpoint" = Ri,
    table "BCSF Run Control" = X,
    table "BCSF Batch Checkpoint" = X,
    codeunit "BCSF Batch Recovery" = X,
    codeunit "BCSF Recovery Rules" = X,
    tabledata "BCSF Run Event" = Ri,
    table "BCSF Run Event" = X,
    table "BCSF Step Metric" = X,
    codeunit "BCSF Run Event Writer" = X,
    codeunit "BCSF Monitoring Mgt" = X,
    page "BCSF Factory Dashboard" = X,
    page "BCSF Run Overview" = X,
    page "BCSF Step Progress" = X,
    page "BCSF Run Events" = X,
    page "BCSF Dashboard Part" = X,
    page "BCSF Factory Role Center" = X,
    codeunit "BCSF Dashboard Data" = X,
    codeunit "BCSF Dashboard Stock" = X,
    codeunit "BCSF Dashboard Commands" = X,
    tabledata "BCSF Validation Result" = Ri,
    table "BCSF Validation Result" = X,
    page "BCSF Validation Results" = X,
    codeunit "BCSF Validation Manager" = X,
    codeunit "BCSF Run Quality" = X,
    tabledata "BCSF Finance Package" = Ri,
    table "BCSF Finance Package" = X,
    codeunit "BCSF Finance Package Mgt" = X,
    codeunit "BCSF Chart Data Mgt" = X,
    codeunit "BCSF Posting Setup Mgt" = X,
    codeunit "BCSF Partner Rules" = X,
    codeunit "BCSF Partner Catalog" = X,
    codeunit "BCSF Partner Children" = X,
    codeunit "BCSF Process Coordinator" = X,
    codeunit "BCSF Sales Generator" = X,
    codeunit "BCSF Sales Setup" = X,
    codeunit "BCSF Sales Documents" = X,
    codeunit "BCSF Sales Evidence" = X,
    codeunit "BCSF Customer Generator" = X,
    codeunit "BCSF Vendor Generator" = X,
    codeunit "BCSF Starter Catalog" = X,
    codeunit "BCSF Scenario Transfer" = X,
    codeunit "BCSF Demo Partner Setup" = X,
    codeunit "BCSF Inventory Generator" = X,
    codeunit "BCSF Item Catalog" = X,
    codeunit "BCSF Drugstore Catalog" = X,
    codeunit "BCSF Warehouse Commit Guard" = X,
    codeunit "BCSF Item Setup" = X,
    codeunit "BCSF Item Masters" = X,
    codeunit "BCSF Item Relations" = X,
    codeunit "BCSF Quick Scenario Run" = X;
}
