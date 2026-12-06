namespace BCScenarioFactory.Projects;

using BCScenarioFactory.Core;
using BCScenarioFactory.DataGeneration;
using BCScenarioFactory.Lifecycle;
using BCScenarioFactory.ModuleRegistry;
using BCScenarioFactory.ScenarioManagement;
using Microsoft.Finance.GeneralLedger.Account;
using Microsoft.Finance.GeneralLedger.Setup;
using Microsoft.Foundation.AuditCodes;
using Microsoft.Foundation.NoSeries;
using Microsoft.Foundation.UOM;
using Microsoft.Inventory.Item;
using Microsoft.Projects.Project.Job;
using Microsoft.Projects.Project.Journal;
using Microsoft.Projects.Project.Ledger;
using Microsoft.Projects.Project.Planning;
using Microsoft.Projects.Project.Posting;
using Microsoft.Projects.Project.Setup;
using Microsoft.Projects.Resources.Ledger;
using Microsoft.Projects.Resources.Resource;
using Microsoft.Purchases.Vendor;
using Microsoft.Sales.Customer;

/// <summary>
/// Company projects of the industry package (standard BC projects): phases with sub tasks, a responsible person per
/// project and per task (resource planning lines), planned dates and, only with captured posting approval, posted
/// resource hours so that standard BC shows the progress. Customers, vendors and items are existing master data of
/// this run or of the company. No item is consumed and nothing is invoiced.
/// </summary>
codeunit 90495 "BCSF Project Generator" implements "BCSF Generator"
{
  Access = Internal;

  procedure DescribeCapabilities(var Capabilities: Record "BCSF Generator Registry" temporary)
  begin
    Capabilities.Init();
    Capabilities."Generator Code" := 'PROJECT.COMPANY';
    Capabilities."Entity Code" := 'PROJECT';
    Capabilities."Module Code" := 'PROJECTS';
    Capabilities.Name := NameLbl;
    Capabilities.Version := '1';
    Capabilities."Contract Version" := 1;
    Capabilities."Minimum Mode" := "BCSF Process Mode"::SetupAndMasterData;
    Capabilities."Maximum Mode" := "BCSF Process Mode"::SetupAndMasterData;
    Capabilities."Maximum Batch Size" := 100;
    Capabilities.Insert();
  end;

  [EventSubscriber(ObjectType::Codeunit, Codeunit::"BCSF Snapshot Writer", 'OnCaptureProjectSetup', '', false, false)]
  local procedure Capture(Scenario: Record "BCSF Scenario"; var Settings: JsonObject)
  var
    Target: Record "BCSF Data Target";
    JobsSetup: Record "Jobs Setup";
    Customer: Record Customer;
    Vendor: Record Vendor;
    Item: Record Item;
    Customers: JsonArray;
    Vendors: JsonArray;
    Items: JsonArray;
  begin
    Target.SetRange("Scenario Id", Scenario."Scenario Id");
    Target.SetRange(Entity, Target.Entity::Project);
    Target.SetFilter(Quantity, '>0');
    if Target.IsEmpty() then
      exit;
    PrepareFoundation();
    JobsSetup.Get();
    // Existing master data of the company; a run that generates its own master data prefers those records.
    Customer.SetRange(Blocked, Customer.Blocked::" ");
    Customer.SetRange("Currency Code", '');
    if Customer.FindSet() then
      repeat
        Customers.Add(Format(Customer.SystemId, 0, 4));
      until (Customer.Next() = 0) or (Customers.Count() >= 20);
    Vendor.SetRange(Blocked, Vendor.Blocked::" ");
    if Vendor.FindSet() then
      repeat
        Vendors.Add(Format(Vendor.SystemId, 0, 4));
      until (Vendor.Next() = 0) or (Vendors.Count() >= 20);
    Item.SetRange(Blocked, false);
    Item.SetRange(Type, Item.Type::Inventory);
    Item.SetFilter("Gen. Prod. Posting Group", '<>%1', '');
    if Item.FindSet() then
      repeat
        Items.Add(Format(Item.SystemId, 0, 4));
      until (Item.Next() = 0) or (Items.Count() >= 20);
    Settings.Add('version', 1);
    Settings.Add('series', JobsSetup."Job Nos.");
    // Posted hours need the same explicit approval as the other posting stages of this template.
    Settings.Add('postingApproved', (Scenario."Process Mode".AsInteger() >= "BCSF Process Mode"::PostedMovements.AsInteger()) and
      Scenario."Sales Posting Approved" and Scenario."Purchase Posting Approved");
    Settings.Add('customers', Customers);
    Settings.Add('vendors', Vendors);
    Settings.Add('items', Items);
  end;

  /// <summary>Additive project foundation: one synthetic person per role. Existing resources and setup are never changed.</summary>
  [CommitBehavior(CommitBehavior::Error)]
  procedure PrepareFoundation()
  var
    JobsSetup: Record "Jobs Setup";
    Measure: Record "Unit of Measure";
    Resource: Record Resource;
    Catalog: Codeunit "BCSF Project Catalog";
    Languages: Codeunit "BCSF Language Mgt";
    Setup: Record "BCSF Factory Setup";
    Guard: Codeunit "BCSF Environment Guard";
    ProductGroup: Code[20];
    Role: Integer;
    German: Boolean;
  begin
    Guard.EnsureCanConfigure(CompanyName());
    if not JobsSetup.Get() or (JobsSetup."Job Nos." = '') then
      Error(NumberSeriesErr);
    if not Measure.Get(HourUnit()) then
      Error(UnitErr, HourUnit());
    if TeamUsable() then
      exit;
    ProductGroup := EnsurePostingRow();
    Setup.Get(Setup.GetSetupKey());
    German := Languages.ResolveDataLanguage(Setup."Default Data Language").AsInteger() = 1;
    for Role := 1 to Catalog.TeamSize() do
      if not Resource.Get(ResourceNo(Role)) then begin
        Resource.Init();
        Resource."No." := ResourceNo(Role);
        Resource.Validate(Name, Catalog.PersonName(Role));
        Resource.Validate(Type, Resource.Type::Person);
        Resource.Insert(true);
        Resource.Validate("Base Unit of Measure", HourUnit());
        Resource.Validate("Gen. Prod. Posting Group", ProductGroup);
        Resource.Validate("Job Title", Catalog.RoleName(Role, German));
        Resource.Validate("Direct Unit Cost", 45 + Role * 5);
        Resource.Validate("Unit Price", 90 + Role * 5);
        Resource.Modify(true);
      end;
  end;

  local procedure EnsurePostingRow(): Code[20]
  var
    Source: Record "General Posting Setup";
    Target: Record "General Posting Setup";
  begin
    Source.SetRange("Gen. Bus. Posting Group", '');
    Source.SetFilter("Gen. Prod. Posting Group", '<>%1', '');
    if Source.FindSet() then
      repeat
        if UsablePosting(Source) then
          exit(Source."Gen. Prod. Posting Group");
      until Source.Next() = 0;
    // Copy only from an already usable matrix row; accounts are never invented.
    Source.Reset();
    Source.SetFilter("Gen. Bus. Posting Group", '<>%1', '');
    Source.SetFilter("Gen. Prod. Posting Group", '<>%1', '');
    if Source.FindSet() then
      repeat
        if UsablePosting(Source) and not Target.Get('', Source."Gen. Prod. Posting Group") then begin
          Target.Init();
          Target.TransferFields(Source, false);
          Target."Gen. Bus. Posting Group" := '';
          Target."Gen. Prod. Posting Group" := Source."Gen. Prod. Posting Group";
          Target.Insert(true);
          exit(Target."Gen. Prod. Posting Group");
        end;
      until Source.Next() = 0;
    Error(PostingRowErr);
  end;

  local procedure UsablePosting(Posting: Record "General Posting Setup"): Boolean
  begin
    exit(UsableAccount(Posting."Inventory Adjmt. Account") and UsableAccount(Posting."Direct Cost Applied Account") and
      UsableAccount(Posting."COGS Account"));
  end;

  local procedure UsableAccount(AccountNo: Code[20]): Boolean
  var
    Account: Record "G/L Account";
  begin
    if AccountNo = '' then
      exit(false);
    if not Account.Get(AccountNo) then
      exit(false);
    exit((Account."Account Type" = Account."Account Type"::Posting) and not Account.Blocked);
  end;

  local procedure TeamUsable(): Boolean
  var
    Resource: Record Resource;
    Catalog: Codeunit "BCSF Project Catalog";
    Role: Integer;
  begin
    for Role := 1 to Catalog.TeamSize() do begin
      if not Resource.Get(ResourceNo(Role)) then
        exit(false);
      if Resource.Blocked or (Resource.Type <> Resource.Type::Person) or (Resource."Gen. Prod. Posting Group" = '') then
        exit(false);
    end;
    exit(true);
  end;

  procedure ResourceNo(Role: Integer): Code[20]
  begin
    exit(CopyStr('BCSF-PRJ' + Format(Role, 0, 9), 1, 20));
  end;

  local procedure HourUnit(): Code[10]
  begin
    exit('STD');
  end;

  procedure CheckPrerequisites(Context: JsonObject; Target: JsonObject; var Findings: JsonArray)
  var
    Finding: JsonObject;
  begin
    Clear(Findings);
    if not TryCheck(Context, Target) then begin
      Finding.Add('code', 'PROJECT.SETUP');
      Finding.Add('message', GetLastErrorText());
      ClearLastError();
      Findings.Add(Finding);
    end;
  end;

  [TryFunction]
  local procedure TryCheck(Context: JsonObject; Target: JsonObject)
  begin
    Check(Context, Target);
  end;

  local procedure Check(Context: JsonObject; Target: JsonObject)
  var
    JobsSetup: Record "Jobs Setup";
    SourceCode: Record "Source Code Setup";
    GL: Record "General Ledger Setup";
    Contract: Codeunit "BCSF Contract JSON";
    Guard: Codeunit "BCSF Environment Guard";
    Numbers: Codeunit "No. Series";
    Settings: JsonObject;
    Token: JsonToken;
    DateFrom: Date;
    DateTo: Date;
  begin
    Contract.CheckTarget(Context, Target);
    if (Contract.GetCode(Target, 'entityCode') <> 'PROJECT') or (Contract.GetCode(Target, 'moduleCode') <> 'PROJECTS') or
      (Contract.GetInteger(Target, 'processMode') <> 0) then
      Error(SetupErr);
    Settings := ReadSettings(Context);
    JobsSetup.Get();
    JobsSetup.TestField("Job Nos.", Contract.GetText(Settings, 'series'));
    Evaluate(DateFrom, Contract.GetText(Context, 'startingDate'), 9);
    Evaluate(DateTo, Contract.GetText(Context, 'endingDate'), 9);
    if Numbers.PeekNextNo(JobsSetup."Job Nos.", DateTo) = '' then
      Error(NumberSeriesErr);
    if not TeamUsable() then
      Error(SetupErr);
    if TargetQuantity(Context, "BCSF Entity Type"::Customer) = 0 then begin
      Settings.Get('customers', Token);
      if Token.AsArray().Count() = 0 then
        Error(CustomerErr);
    end;
    CheckPermission(Database::Job);
    CheckPermission(Database::"Job Task");
    CheckPermission(Database::"Job Planning Line");
    if not Contract.GetBoolean(Settings, 'postingApproved') then
      exit;
    SourceCode.Get();
    SourceCode.TestField("Job Journal");
    Guard.EnsureCodeunitAccess(Codeunit::"Job Jnl.-Post Line");
    Guard.EnsurePostingTableAccess(Database::"Job Ledger Entry", false);
    Guard.EnsurePostingTableAccess(Database::"Res. Ledger Entry", false);
    GL.Get();
    if ((GL."Allow Posting From" <> 0D) and (DateFrom < GL."Allow Posting From")) or
      ((GL."Allow Posting To" <> 0D) and (DateTo > GL."Allow Posting To")) then
      Error(SetupErr);
  end;

  local procedure CheckPermission(TableId: Integer)
  var
    Row: RecordRef;
  begin
    Row.Open(TableId);
    if not Row.ReadPermission() or not Row.WritePermission() then
      Error(PermissionErr, Row.Caption());
    Row.Close();
  end;

  local procedure ReadSettings(Context: JsonObject): JsonObject
  var
    Contract: Codeunit "BCSF Contract JSON";
    Token: JsonToken;
  begin
    if not Context.Get('projectSetup', Token) then
      Error(SetupErr);
    if Contract.GetInteger(Token.AsObject(), 'version') <> 1 then
      Error(SetupErr);
    exit(Token.AsObject());
  end;

  local procedure TargetQuantity(Context: JsonObject; Entity: Enum "BCSF Entity Type"): Integer
  var
    Contract: Codeunit "BCSF Contract JSON";
    Targets: JsonToken;
    Token: JsonToken;
  begin
    Context.Get('targets', Targets);
    foreach Token in Targets.AsArray() do
      if Contract.GetInteger(Token.AsObject(), 'entity') = Entity.AsInteger() then
        exit(Contract.GetInteger(Token.AsObject(), 'quantity'));
    exit(0);
  end;

  procedure GetDependencies(Context: JsonObject; Target: JsonObject; var Dependencies: JsonArray)
  begin
    Clear(Dependencies);
    AddDependency(Context, "BCSF Entity Type"::Customer, 'CUSTOMER', 'SALES', Dependencies);
    AddDependency(Context, "BCSF Entity Type"::Vendor, 'VENDOR', 'PURCHASING', Dependencies);
    AddDependency(Context, "BCSF Entity Type"::Item, 'ITEM', 'INVENTORY', Dependencies);
  end;

  local procedure AddDependency(Context: JsonObject; Entity: Enum "BCSF Entity Type"; EntityCode: Code[30]; ModuleCode: Code[30]; var Dependencies: JsonArray)
  var
    Requirement: JsonObject;
  begin
    if TargetQuantity(Context, Entity) = 0 then
      exit;
    Requirement.Add('entityCode', EntityCode);
    Requirement.Add('moduleCode', ModuleCode);
    Requirement.Add('kind', "BCSF Dependency Kind"::Required.AsInteger());
    Requirement.Add('minimumMode', 0);
    Requirement.Add('maximumMode', 0);
    Dependencies.Add(Requirement);
  end;

  procedure PlanBatches(Context: JsonObject; Target: JsonObject; FirstKey: Integer; MaximumBatches: Integer; var Batches: JsonArray)
  var
    Rules: Codeunit "BCSF Partner Rules";
  begin
    Rules.Plan('PROJECT', Context, Target, FirstKey, MaximumBatches, Batches);
  end;

  [CommitBehavior(CommitBehavior::Error)]
  procedure ExecuteBatch(Context: JsonObject; Target: JsonObject; Batch: JsonObject; var Result: JsonObject)
  var
    Entry: Record "BCSF Generated Record";
    Rules: Codeunit "BCSF Partner Rules";
    Contract: Codeunit "BCSF Contract JSON";
    Guard: Codeunit "BCSF Environment Guard";
    RunId: Guid;
    BatchId: Guid;
    LogicalKey: Integer;
  begin
    Rules.EnsureExecution(Context, Target, Batch, 'PROJECT.COMPANY', RunId, BatchId);
    Check(Context, Target);
    if Contract.GetBoolean(ReadSettings(Context), 'postingApproved') then
      Guard.EnsureCanGenerate(CompanyName(), "BCSF Process Mode"::PostedMovements, 1, 1, true);
    for LogicalKey := Contract.GetInteger(Batch, 'firstKey') to Contract.GetInteger(Batch, 'lastKey') do begin
      if Entry.Get(RunId, 'PROJECT', LogicalKey, 'PROJECT') then
        Error(ResultErr);
      CreateProject(Context, RunId, BatchId, LogicalKey);
    end;
    Rules.MakeResult(Context, Batch, 'PROJECT.COMPANY', Result);
  end;

  /// <summary>Target progress in percent: 100 is finished, 0 is not started yet.</summary>
  procedure Progress(LogicalKey: Integer): Integer
  var
    Value: Integer;
  begin
    Evaluate(Value, SelectStr(CatalogIndex(LogicalKey), '65,30,100,0,85,45,100,0'));
    exit(Value);
  end;

  local procedure CatalogIndex(LogicalKey: Integer): Integer
  var
    Catalog: Codeunit "BCSF Project Catalog";
  begin
    exit(1 + ((LogicalKey - 1) mod Catalog.ProjectsPerIndustry()));
  end;

  local procedure TaskDays(Context: JsonObject; LogicalKey: Integer): Integer
  var
    Seed: Codeunit "BCSF Seed Engine";
  begin
    exit(Seed.SampleInteger(Context, 'PROJECT', Format(LogicalKey, 0, 9), 'TASK-DAYS', 8, 18));
  end;

  /// <summary>Nine sequential sub tasks. The start is chosen so that the end of the captured period matches the target progress.</summary>
  local procedure ProjectStart(Context: JsonObject; LogicalKey: Integer; ReferenceDate: Date): Date
  var
    Duration: Integer;
    Percent: Integer;
  begin
    Duration := 9 * TaskDays(Context, LogicalKey);
    Percent := Progress(LogicalKey);
    case Percent of
      0:
        exit(ReferenceDate + 14);
      100:
        exit(ReferenceDate - Duration - 20);
    end;
    exit(ReferenceDate - Round(Duration * Percent / 100, 1));
  end;

  local procedure CreateProject(Context: JsonObject; RunId: Guid; BatchId: Guid; LogicalKey: Integer)
  var
    Job: Record Job;
    Customer: Record Customer;
    Registry: Codeunit "BCSF Record Registry";
    Contract: Codeunit "BCSF Contract JSON";
    Catalog: Codeunit "BCSF Project Catalog";
    Parts: List of [Text];
    Phase: List of [Text];
    Settings: JsonObject;
    NoParent: Guid;
    JobId: Guid;
    DateFrom: Date;
    ReferenceDate: Date;
    Start: Date;
    TaskStart: Date;
    Days: Integer;
    PhaseIndex: Integer;
    TaskIndex: Integer;
    Sequence: Integer;
    Role: Integer;
    PhaseStartNo: Integer;
    Name: Text;
    Posting: Boolean;
    German: Boolean;
  begin
    Settings := ReadSettings(Context);
    Posting := Contract.GetBoolean(Settings, 'postingApproved');
    German := Contract.GetInteger(Context, 'dataLanguage') = 1;
    Evaluate(DateFrom, Contract.GetText(Context, 'startingDate'), 9);
    Evaluate(ReferenceDate, Contract.GetText(Context, 'endingDate'), 9);
    Days := TaskDays(Context, LogicalKey);
    Start := ProjectStart(Context, LogicalKey, ReferenceDate);
    Parts := Catalog.Definition(Contract.GetText(Context, 'profileCode'), CatalogIndex(LogicalKey), German).Split('|');
    Name := Parts.Get(1);
    if LogicalKey > Catalog.ProjectsPerIndustry() then
      Name += ' ' + Format(1 + ((LogicalKey - 1) div Catalog.ProjectsPerIndustry()), 0, 9);
    FindCustomer(Context, LogicalKey, Customer);

    Job.Init();
    Job.Insert(true);
    Job.Validate("Bill-to Customer No.", Customer."No.");
    Job.Validate(Description, CopyStr(Name, 1, MaxStrLen(Job.Description)));
    Job.Validate("Starting Date", Start);
    Job.Validate("Ending Date", Start + 9 * Days - 1);
    Job.Validate("Person Responsible", ResourceNo(1));
    Job."Apply Usage Link" := true;
    Job."Allow Schedule/Contract Lines" := true;
    case true of
      (Progress(LogicalKey) = 0) and (CatalogIndex(LogicalKey) = 8):
        Job.Validate(Status, Job.Status::Quote);
      Progress(LogicalKey) = 0:
        Job.Validate(Status, Job.Status::Planning);
      else
        Job.Validate(Status, Job.Status::Open);
    end;
    Job.Modify(true);
    JobId := Registry.RegisterResult(RunId, 'PROJECT', LogicalKey, 'PROJECT', BatchId, Job.RecordId(), NoParent);

    CreateTask(RunId, BatchId, LogicalKey, JobId, Job."No.", '1000', Name, "Job Task Type"::"Begin-Total", '', 0);
    for PhaseIndex := 1 to 3 do begin
      Phase := Parts.Get(PhaseIndex + 1).Split('~');
      Evaluate(Role, Phase.Get(2));
      PhaseStartNo := (PhaseIndex + 1) * 1000;
      CreateTask(RunId, BatchId, LogicalKey, JobId, Job."No.", TaskNo(PhaseStartNo), Phase.Get(1), "Job Task Type"::"Begin-Total", '', 1);
      for TaskIndex := 1 to 3 do begin
        TaskStart := Start + Sequence * Days;
        Sequence += 1;
        Name := Phase.Get(TaskIndex + 2);
        // The first work package of the second phase names the partner and carries the material of an existing item.
        if (PhaseIndex = 2) and (TaskIndex = 1) then
          Name := WithVendor(Context, LogicalKey, Name);
        CreateTask(RunId, BatchId, LogicalKey, JobId, Job."No.", TaskNo(PhaseStartNo + TaskIndex * 100), Name, "Job Task Type"::Posting, '', 2);
        // Responsible person of the work package at its start, review by the project lead at its end.
        CreateResourceLine(RunId, BatchId, LogicalKey, JobId, Job."No.", TaskNo(PhaseStartNo + TaskIndex * 100), 10000, ResourceNo(Role), TaskStart, 8 * Days div 2);
        CreateResourceLine(RunId, BatchId, LogicalKey, JobId, Job."No.", TaskNo(PhaseStartNo + TaskIndex * 100), 20000, ResourceNo(1), TaskStart + Days - 1, 4);
        if (PhaseIndex = 2) and (TaskIndex = 1) then
          CreateMaterialLine(Context, RunId, BatchId, LogicalKey, JobId, Job."No.", TaskNo(PhaseStartNo + TaskIndex * 100), TaskStart);
      end;
      CreateTask(RunId, BatchId, LogicalKey, JobId, Job."No.", TaskNo(PhaseStartNo + 900), PhaseTotal(Phase.Get(1), German), "Job Task Type"::"End-Total",
        TaskNo(PhaseStartNo) + '..' + TaskNo(PhaseStartNo + 900), 1);
    end;
    CreateTask(RunId, BatchId, LogicalKey, JobId, Job."No.", '9000', PhaseTotal(Parts.Get(1), German), "Job Task Type"::"End-Total", '1000..9000', 0);

    if not Posting or (Progress(LogicalKey) = 0) then
      exit;
    PostHours(RunId, BatchId, LogicalKey, JobId, Job."No.", DateFrom, ReferenceDate, Days);
    if Progress(LogicalKey) = 100 then begin
      Job.Get(Job."No.");
      Job.Validate(Status, Job.Status::Completed);
      // The standard completion moves the ending date; keep the planned timeline for the schedule.
      Job."Ending Date" := Start + 9 * Days - 1;
      Job.Modify(true);
    end;
  end;

  local procedure TaskNo(Value: Integer): Code[20]
  begin
    exit(Format(Value, 0, 9));
  end;

  local procedure PhaseTotal(Name: Text; German: Boolean): Text
  begin
    if German then
      exit('Summe ' + Name);
    exit('Total ' + Name);
  end;

  local procedure FindCustomer(Context: JsonObject; LogicalKey: Integer; var Customer: Record Customer)
  var
    Id: Guid;
  begin
    if not FindMaster(Context, LogicalKey, "BCSF Entity Type"::Customer, 'CUSTOMER', 'customers', Id) then
      Error(CustomerErr);
    Customer.GetBySystemId(Id);
    Customer.TestField(Blocked, Customer.Blocked::" ");
    Customer.TestField("Currency Code", '');
  end;

  /// <summary>Master data of this run when the run generates it, otherwise the captured records of the company.</summary>
  local procedure FindMaster(Context: JsonObject; LogicalKey: Integer; Entity: Enum "BCSF Entity Type"; NodeCode: Code[30]; ArrayName: Text; var Id: Guid): Boolean
  var
    Entry: Record "BCSF Generated Record";
    Contract: Codeunit "BCSF Contract JSON";
    Token: JsonToken;
    Value: JsonToken;
    RunId: Guid;
    Count: Integer;
  begin
    Count := TargetQuantity(Context, Entity);
    if Count > 0 then begin
      Evaluate(RunId, Contract.GetText(Context, 'runId'));
      if not Entry.Get(RunId, NodeCode, 1 + ((LogicalKey - 1) mod Count), NodeCode) then
        exit(false);
      Id := Entry."Record SystemId";
      exit(true);
    end;
    ReadSettings(Context).Get(ArrayName, Token);
    if Token.AsArray().Count() = 0 then
      exit(false);
    Token.AsArray().Get((LogicalKey - 1) mod Token.AsArray().Count(), Value);
    Evaluate(Id, Value.AsValue().AsText());
    exit(true);
  end;

  local procedure WithVendor(Context: JsonObject; LogicalKey: Integer; Name: Text): Text
  var
    Vendor: Record Vendor;
    Id: Guid;
  begin
    if FindMaster(Context, LogicalKey, "BCSF Entity Type"::Vendor, 'VENDOR', 'vendors', Id) then
      if Vendor.GetBySystemId(Id) then
        exit(Name + ' - ' + Vendor.Name);
    exit(Name);
  end;

  local procedure CreateTask(RunId: Guid; BatchId: Guid; LogicalKey: Integer; JobId: Guid; JobNo: Code[20]; No: Code[20]; Description: Text; TaskType: Enum "Job Task Type"; Totaling: Text[250]; Indentation: Integer)
  var
    Task: Record "Job Task";
    Registry: Codeunit "BCSF Record Registry";
  begin
    Task.Init();
    Task.Validate("Job No.", JobNo);
    Task.Validate("Job Task No.", No);
    Task.Validate(Description, CopyStr(Description, 1, MaxStrLen(Task.Description)));
    Task.Validate("Job Task Type", TaskType);
    Task.Insert(true);
    if Totaling <> '' then
      Task.Validate(Totaling, Totaling);
    Task.Indentation := Indentation;
    Task.Modify(true);
    Registry.RegisterResult(RunId, 'PROJECT', LogicalKey, CopyStr('TASK-' + No, 1, 30), BatchId, Task.RecordId(), JobId);
  end;

  local procedure CreateResourceLine(RunId: Guid; BatchId: Guid; LogicalKey: Integer; JobId: Guid; JobNo: Code[20]; No: Code[20]; LineNo: Integer; ResourceCode: Code[20]; PlanningDate: Date; Hours: Decimal)
  var
    Line: Record "Job Planning Line";
  begin
    Line.Init();
    Line.Validate("Job No.", JobNo);
    Line.Validate("Job Task No.", No);
    Line."Line No." := LineNo;
    Line.Validate("Line Type", Line."Line Type"::Budget);
    Line.Insert(true);
    Line.Validate("Planning Date", PlanningDate);
    Line.Validate(Type, Line.Type::Resource);
    Line.Validate("No.", ResourceCode);
    Line.Validate(Quantity, Hours);
    Line.Modify(true);
    RegisterLine(RunId, BatchId, LogicalKey, JobId, Line);
  end;

  /// <summary>Billable material line: it shows the item without changing stock or the budget based progress.</summary>
  local procedure CreateMaterialLine(Context: JsonObject; RunId: Guid; BatchId: Guid; LogicalKey: Integer; JobId: Guid; JobNo: Code[20]; No: Code[20]; PlanningDate: Date)
  var
    Line: Record "Job Planning Line";
    Item: Record Item;
    Id: Guid;
  begin
    if not FindMaster(Context, LogicalKey, "BCSF Entity Type"::Item, 'ITEM', 'items', Id) then
      exit;
    if not Item.GetBySystemId(Id) then
      exit;
    if Item.Blocked or (Item."Item Tracking Code" <> '') or (Item."Gen. Prod. Posting Group" = '') then
      exit;
    Line.Init();
    Line.Validate("Job No.", JobNo);
    Line.Validate("Job Task No.", No);
    Line."Line No." := 30000;
    Line.Validate("Line Type", Line."Line Type"::Billable);
    Line.Insert(true);
    Line.Validate("Planning Date", PlanningDate);
    Line.Validate(Type, Line.Type::Item);
    Line.Validate("No.", Item."No.");
    Line.Validate(Quantity, 1 + (LogicalKey mod 5));
    Line.Modify(true);
    RegisterLine(RunId, BatchId, LogicalKey, JobId, Line);
  end;

  local procedure RegisterLine(RunId: Guid; BatchId: Guid; LogicalKey: Integer; JobId: Guid; Line: Record "Job Planning Line")
  var
    Registry: Codeunit "BCSF Record Registry";
  begin
    Registry.RegisterResult(RunId, 'PROJECT', LogicalKey,
      CopyStr('PLAN-' + Line."Job Task No." + '-' + Format(Line."Line No.", 0, 9), 1, 30), BatchId, Line.RecordId(), JobId);
  end;

  /// <summary>Finished work packages are posted in full, the current one by elapsed days; reviews only when finished.</summary>
  local procedure PostHours(RunId: Guid; BatchId: Guid; LogicalKey: Integer; JobId: Guid; JobNo: Code[20]; DateFrom: Date; ReferenceDate: Date; Days: Integer)
  var
    PlanningLine: Record "Job Planning Line";
    TempLine: Record "Job Journal Line" temporary;
    SourceCode: Record "Source Code Setup";
    JobEntry: Record "Job Ledger Entry";
    PostLine: Codeunit "Job Jnl.-Post Line";
    Registry: Codeunit "BCSF Record Registry";
    PostingDate: Date;
    Hours: Decimal;
    LineIndex: Integer;
  begin
    SourceCode.Get();
    PlanningLine.SetRange("Job No.", JobNo);
    PlanningLine.SetRange(Type, PlanningLine.Type::Resource);
    PlanningLine.FindSet();
    repeat
      Hours := 0;
      if PlanningLine."Line No." = 10000 then begin
        if PlanningLine."Planning Date" + Days - 1 <= ReferenceDate then
          Hours := PlanningLine.Quantity
        else
          if PlanningLine."Planning Date" <= ReferenceDate then
            Hours := Round(PlanningLine.Quantity * (ReferenceDate - PlanningLine."Planning Date" + 1) / Days, 1);
      end else
        if PlanningLine."Planning Date" <= ReferenceDate then
          Hours := PlanningLine.Quantity;
      if Hours > 0 then begin
        PostingDate := PlanningLine."Planning Date";
        if PostingDate > ReferenceDate then
          PostingDate := ReferenceDate;
        if PostingDate < DateFrom then
          PostingDate := DateFrom;
        LineIndex += 1;
        TempLine.Init();
        TempLine."Line No." := LineIndex * 10000;
        TempLine.Validate("Job No.", JobNo);
        TempLine.Validate("Job Task No.", PlanningLine."Job Task No.");
        TempLine.Validate("Posting Date", PostingDate);
        TempLine.Validate("Document Date", PostingDate);
        TempLine."Document No." := JobNo;
        TempLine.Validate(Type, TempLine.Type::Resource);
        TempLine.Validate("No.", PlanningLine."No.");
        TempLine.Validate(Quantity, Hours);
        TempLine.Validate("Job Planning Line No.", PlanningLine."Line No.");
        TempLine."Source Code" := SourceCode."Job Journal";
        // Temporary line without journal template/batch: the standard OnInsert would require both.
        TempLine.Insert();
      end;
    until PlanningLine.Next() = 0;
    if not TempLine.FindSet() then
      exit;
    repeat
      PostLine.RunWithCheck(TempLine);
    until TempLine.Next() = 0;
    JobEntry.SetRange("Job No.", JobNo);
    JobEntry.SetRange("Entry Type", JobEntry."Entry Type"::Usage);
    if not JobEntry.FindSet() then
      Error(ResultErr);
    repeat
      Registry.RegisterResult(RunId, 'PROJECT', LogicalKey, CopyStr('USAGE-' + Format(JobEntry."Entry No.", 0, 9), 1, 30), BatchId, JobEntry.RecordId(), JobId);
    until JobEntry.Next() = 0;
  end;

  procedure ValidateOutput(Context: JsonObject; Target: JsonObject; Batch: JsonObject; Result: JsonObject; var Findings: JsonArray)
  var
    Entry: Record "BCSF Generated Record";
    Job: Record Job;
    Task: Record "Job Task";
    PlanningLine: Record "Job Planning Line";
    JobEntry: Record "Job Ledger Entry";
    Contract: Codeunit "BCSF Contract JSON";
    Registry: Codeunit "BCSF Record Registry";
    RunId: Guid;
    BatchId: Guid;
    LogicalKey: Integer;
    Count: Integer;
    Posting: Boolean;
  begin
    Clear(Findings);
    Contract.CheckBatch(Context, Target, Batch);
    Evaluate(RunId, Contract.GetText(Context, 'runId'));
    Evaluate(BatchId, Contract.GetText(Context, 'batchId'));
    Posting := Contract.GetBoolean(ReadSettings(Context), 'postingApproved');
    for LogicalKey := Contract.GetInteger(Batch, 'firstKey') to Contract.GetInteger(Batch, 'lastKey') do begin
      Entry.Get(RunId, 'PROJECT', LogicalKey, 'PROJECT');
      Entry.TestField("Batch Id", BatchId);
      Entry.TestField("Table Id", Database::Job);
      Job.GetBySystemId(Entry."Record SystemId");
      Job.TestField("Person Responsible", ResourceNo(1));
      // Project total, three phases with begin and end total and three work packages each.
      Task.SetRange("Job No.", Job."No.");
      if Task.Count() <> 17 then
        Error(ResultErr);
      PlanningLine.SetRange("Job No.", Job."No.");
      PlanningLine.SetRange(Type, PlanningLine.Type::Resource);
      if PlanningLine.Count() <> 18 then
        Error(ResultErr);
      JobEntry.SetRange("Job No.", Job."No.");
      if (Posting and (Progress(LogicalKey) > 0)) = JobEntry.IsEmpty() then
        Error(ResultErr);
      Count += 1;
    end;
    Entry.Reset();
    Entry.SetRange("Batch Id", BatchId);
    if (Count <> Contract.GetInteger(Result, 'processedUnits')) or (Entry.Count() <> Contract.GetInteger(Result, 'createdRecords')) then
      Error(ResultErr);
    if Entry.FindSet() then
      repeat
        if not Registry.ExistsByIdentity(Entry) then
          Error(ResultErr);
      until Entry.Next() = 0;
  end;

  procedure Resume(Context: JsonObject; Target: JsonObject; Batch: JsonObject; var Result: JsonObject)
  begin
    Error(ResultErr);
  end;

  var
    NameLbl: Label 'Company Projects with Tasks, Responsibilities and Progress';
    SetupErr: Label 'Company projects require the captured project setup, the synthetic project team and an allowed posting period.';
    NumberSeriesErr: Label 'Enter a usable project number series in Projects Setup before generating projects.';
    UnitErr: Label 'The unit of measure %1 for project hours is missing. Complete the company foundation first.', Comment = '%1 = unit of measure code';
    PostingRowErr: Label 'No usable general posting setup row is available for the project team. Complete the posting setup first.';
    CustomerErr: Label 'Company projects need at least one unblocked customer without foreign currency.';
    PermissionErr: Label 'Read or write permission is missing for %1. Review standard project permissions.', Comment = '%1 = table caption';
    ResultErr: Label 'Company project results are missing, changed or already recorded. Review the batch; uncertain work is not repeated.';
}
