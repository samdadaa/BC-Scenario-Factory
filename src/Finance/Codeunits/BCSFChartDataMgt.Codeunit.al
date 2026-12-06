namespace BCScenarioFactory.Finance;

using BCScenarioFactory.Core;
using BCScenarioFactory.SetupManager;
using Microsoft.Finance.GeneralLedger.Account;

/// <summary>
/// Adds the packaged DATEV standard chart (SKR03 / SKR04) to the G/L accounts of the test company.
/// The versioned data lives in the app resources (Resources/Charts/SKR0x.csv); see docs/DATEV_CHART.md for the format.
/// Existing accounts are never changed. Missing accounts are inserted once, independent of the package size.
/// </summary>
codeunit 90409 "BCSF Chart Data Mgt"
{
  Access = Internal;

  /// <summary>Checks (Write = false) or applies (Write = true) the missing chart accounts. Existing accounts stay untouched.</summary>
  internal procedure SyncChart(Mode: Enum "BCSF Finance Mode"; DomesticGroup: Code[20]; ServiceGroup: Code[20]; ReducedGroup: Code[20]; ZeroGroup: Code[20]; FreeGroup: Code[20]; NotTaxableGroup: Code[20]; Write: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
  var
    Account: Record "G/L Account";
    FinanceMgt: Codeunit "BCSF Finance Package Mgt";
    SetupManager: Codeunit "BCSF Setup Manager";
    Lines: List of [Text];
    Fields: List of [Text];
    Line: Text;
    Header: Text;
    AccountNo: Code[20];
    Total: Integer;
    Existing: Integer;
    Missing: Integer;
    Skipped: Integer;
    CanInsert: Boolean;
  begin
    Account.SecurityFiltering(SecurityFilter::Disallowed);
    if not Account.ReadPermission() then begin
      if Write then
        Error(PermissionErr);
      SetupManager.AddFinding(TempDiff, ChartName(Mode), true, PermissionLbl, ResolveLbl);
      exit;
    end;
    LoadLines(Mode, Header, Lines);
    CanInsert := FinanceMgt.HasSetupWritePermission(Database::"G/L Account", true);
    foreach Line in Lines do begin
      Fields := Line.Split(';');
      if Fields.Count() <> 8 then
        Error(DataErr, ChartKey(Mode));
      AccountNo := CopyStr(Fields.Get(1), 1, MaxStrLen(Account."No."));
      Total += 1;
      if Account.Get(AccountNo) then begin
        Existing += 1;
        if Account."Account Type" <> Account."Account Type"::Posting then
          Skipped += 1;
      end else begin
        Missing += 1;
        if Write then begin
          if not CanInsert then
            Error(PermissionErr);
          InsertAccount(Fields, DomesticGroup, ServiceGroup, ReducedGroup, ZeroGroup, FreeGroup, NotTaxableGroup);
        end;
      end;
    end;
    if Write then
      exit;
    if (Missing > 0) and not CanInsert then begin
      SetupManager.AddFinding(TempDiff, ChartName(Mode), true, PermissionLbl, ResolveLbl);
      exit;
    end;
    SetupManager.AddFinding(TempDiff, StrSubstNo(RequirementLbl, ChartKey(Mode), HeaderValue(Header, 'edition'), HeaderValue(Header, 'article')), false,
      StrSubstNo(FindingLbl, Total, Existing, Missing, Skipped), ActionLbl);
  end;

  /// <summary>Returns the data lines of the packaged chart (without the header line) for checks and tests.</summary>
  internal procedure GetChartRows(Mode: Enum "BCSF Finance Mode"; var Lines: List of [Text])
  var
    Header: Text;
  begin
    LoadLines(Mode, Header, Lines);
  end;

  local procedure LoadLines(Mode: Enum "BCSF Finance Mode"; var Header: Text; var Lines: List of [Text])
  var
    Content: InStream;
    Line: Text;
    Declared: Integer;
  begin
    Clear(Lines);
    Header := '';
    NavApp.GetResource(ResourceName(Mode), Content, TextEncoding::UTF8);
    while not Content.EOS() do begin
      Content.ReadText(Line);
      if Line <> '' then
        if Header = '' then
          Header := Line
        else
          Lines.Add(Line);
    end;
    if not Header.StartsWith('#BCSF-CHART;format=1;chart=' + ChartKey(Mode) + ';') then
      Error(DataErr, ChartKey(Mode));
    if not Evaluate(Declared, HeaderValue(Header, 'rows')) then
      Error(DataErr, ChartKey(Mode));
    if Declared <> Lines.Count() then
      Error(DataErr, ChartKey(Mode));
  end;

  local procedure InsertAccount(Fields: List of [Text]; DomesticGroup: Code[20]; ServiceGroup: Code[20]; ReducedGroup: Code[20]; ZeroGroup: Code[20]; FreeGroup: Code[20]; NotTaxableGroup: Code[20])
  var
    Account: Record "G/L Account";
    Link: Text;
    GenProduct: Code[20];
    VATProduct: Code[20];
    IsSale: Boolean;
  begin
    Account.Init();
    Account."No." := CopyStr(Fields.Get(1), 1, MaxStrLen(Account."No."));
    Account.Validate(Name, CopyStr(Fields.Get(2), 1, MaxStrLen(Account.Name)));
    Account."Account Type" := Account."Account Type"::Posting;
    Account."Account Category" := GetCategory(Fields.Get(4));
    if Fields.Get(5) = 'I' then
      Account."Income/Balance" := Account."Income/Balance"::"Income Statement"
    else
      Account."Income/Balance" := Account."Income/Balance"::"Balance Sheet";
    Account."Direct Posting" := Fields.Get(6) = '1';
    Link := Fields.Get(7);
    if (Link <> '') and Account."Direct Posting" then begin
      IsSale := Link.StartsWith('S');
      if IsSale then
        Account."Gen. Posting Type" := Account."Gen. Posting Type"::Sale
      else
        Account."Gen. Posting Type" := Account."Gen. Posting Type"::Purchase;
      case CopyStr(Link, 2) of
        '19':
          begin
            VATProduct := DomesticGroup;
            if IsSale then
              GenProduct := DomesticGroup
            else
              GenProduct := ServiceGroup;
          end;
        '7':
          begin
            VATProduct := ReducedGroup;
            GenProduct := ReducedGroup;
          end;
        'F':
          begin
            // Tax exempt: own VAT product group, the general product group of the zero rate carries the accounts.
            VATProduct := FreeGroup;
            GenProduct := ZeroGroup;
          end;
        'N':
          begin
            VATProduct := NotTaxableGroup;
            GenProduct := ZeroGroup;
          end;
        else begin
          VATProduct := ZeroGroup;
          GenProduct := ZeroGroup;
        end;
      end;
      Account.Validate("Gen. Bus. Posting Group", DomesticGroup);
      Account.Validate("Gen. Prod. Posting Group", GenProduct);
      Account.Validate("VAT Prod. Posting Group", VATProduct);
    end;
    Account.Insert(true);
  end;

  local procedure GetCategory(CategoryCode: Text): Enum "G/L Account Category"
  var
    Result: Enum "G/L Account Category";
  begin
    case CategoryCode of
      'A':
        Result := Result::Assets;
      'L':
        Result := Result::Liabilities;
      'E':
        Result := Result::Equity;
      'I':
        Result := Result::Income;
      'C':
        Result := Result::"Cost of Goods Sold";
      'X':
        Result := Result::Expense;
    end;
    exit(Result);
  end;

  local procedure HeaderValue(Header: Text; KeyName: Text): Text
  var
    Part: Text;
  begin
    foreach Part in Header.Split(';') do
      if Part.StartsWith(KeyName + '=') then
        exit(CopyStr(Part, StrLen(KeyName) + 2));
    exit('');
  end;

  local procedure ResourceName(Mode: Enum "BCSF Finance Mode"): Text
  begin
    exit('Charts/' + ChartKey(Mode) + '.csv');
  end;

  local procedure ChartKey(Mode: Enum "BCSF Finance Mode"): Text
  begin
    case Mode of
      Mode::SKR03:
        exit('SKR03');
      Mode::SKR04:
        exit('SKR04');
    end;
    Error(DataErr, Format(Mode));
  end;

  local procedure ChartName(Mode: Enum "BCSF Finance Mode"): Text
  begin
    exit(StrSubstNo(ChartNameLbl, ChartKey(Mode)));
  end;

  var
    DataErr: Label 'The packaged chart data for %1 is missing or damaged. Reinstall the app.', Comment = '%1 = chart name or account number';
    PermissionErr: Label 'Creating the missing chart accounts requires effective read and insert permissions on G/L accounts in this test company.';
    PermissionLbl: Label 'Required standard read or write permission is missing.';
    ResolveLbl: Label 'Review the standard BC setup or permissions before applying. No existing setup will be overwritten.';
    ChartNameLbl: Label 'DATEV chart %1', Comment = '%1 = SKR03 or SKR04';
    RequirementLbl: Label 'DATEV chart %1, edition %2, article %3', Comment = '%1 = chart, %2 = edition year, %3 = DATEV article number';
    FindingLbl: Label '%1 accounts in the chart data: %2 already exist, %3 will be created, %4 existing numbers belong to non-posting accounts and are skipped.', Comment = '%1 = total, %2 = existing, %3 = missing, %4 = skipped';
    ActionLbl: Label 'The complete chart is applied for every package size. Missing accounts are added once; existing accounts are never changed.';
}
