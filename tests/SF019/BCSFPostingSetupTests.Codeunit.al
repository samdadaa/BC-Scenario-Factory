#if BCSFTESTS
namespace BCScenarioFactory.Finance.Tests;

using BCScenarioFactory.Core;
using BCScenarioFactory.Finance;
using BCScenarioFactory.SetupManager;
using Microsoft.Finance.GeneralLedger.Account;
using Microsoft.Finance.GeneralLedger.Setup;
using Microsoft.Finance.VAT.Setup;

/// <summary>SCF-FIN / SF-062: central posting setup data (Resources/Charts/PostingSetup.csv) and its idempotent application. Not executed locally (no BC test run available).</summary>
codeunit 90702 "BCSF Posting Setup Tests"
{
  Subtype = Test;

  [Test]
  procedure SetupDataSKR03IsConsistent()
  begin
    CheckSetupData("BCSF Finance Mode"::SKR03);
  end;

  [Test]
  procedure SetupDataSKR04IsConsistent()
  begin
    CheckSetupData("BCSF Finance Mode"::SKR04);
  end;

  [Test]
  procedure CompleteSKR03CreatesMatricesOnceAndKeepsExistingSetup()
  begin
    CheckComplete("BCSF Finance Mode"::SKR03, '4964', 'LIZENZEN03');
  end;

  [Test]
  procedure CompleteSKR04CreatesMatricesOnceAndKeepsExistingSetup()
  begin
    CheckComplete("BCSF Finance Mode"::SKR04, '6837', 'LIZENZEN04');
  end;

  local procedure CheckSetupData(Mode: Enum "BCSF Finance Mode")
  var
    PostingSetup: Codeunit "BCSF Posting Setup Mgt";
    ChartData: Codeunit "BCSF Chart Data Mgt";
    Rows: List of [Text];
    ChartLines: List of [Text];
    ChartNumbers: List of [Text];
    Keys: List of [Text];
    Fields: List of [Text];
    Parts: List of [Text];
    Row: Text;
    Line: Text;
    Value: Text;
    Index: Integer;
    Position: Integer;
    GroupCount: Integer;
  begin
    PostingSetup.GetSetupRows(Rows);
    ChartData.GetChartRows(Mode, ChartLines);
    foreach Line in ChartLines do
      ChartNumbers.Add(Line.Split(';').Get(1));
    Position := 1;
    if Mode = Mode::SKR04 then
      Position := 2;
    foreach Row in Rows do begin
      Fields := Row.Split(';');
      case Fields.Get(1) of
        'GROUP':
          begin
            GroupCount += 1;
            Assert(Fields.Count() = 8, 'A group row has eight fields.');
            Assert(not Keys.Contains('G' + Fields.Get(2)), 'Group keys must be unique.');
            Keys.Add('G' + Fields.Get(2));
            Assert(StrLen(Fields.Get(2)) <= 18, 'The group key plus the two digit suffix must fit a Code[20].');
            Assert(Fields.Get(7) <> '', 'A group needs a purchase account.');
          end;
        'VATROW':
          Assert(Fields.Count() = 11, 'A VAT row has eleven fields.');
        'DISC':
          Assert(Fields.Count() = 10, 'The discount row has ten fields.');
        'RANGE':
          Assert(Fields.Count() = 5, 'A range row has five fields.');
      end;
      if Fields.Get(1) in ['GROUP', 'VATROW', 'DISC', 'PARTNER', 'BANK'] then
        for Index := 2 to Fields.Count() do begin
          Value := Fields.Get(Index);
          if Value.Contains('|') then begin
            Parts := Value.Split('|');
            Assert(Parts.Count() = 2, 'Account values are SKR03|SKR04 pairs.');
            Assert(ChartNumbers.Contains(Parts.Get(Position)), 'A referenced account is not in the chart data: ' + Parts.Get(Position));
          end;
        end;
    end;
    Assert(GroupCount >= 20, 'The product posting groups of the ticket must be defined.');
  end;

  local procedure CheckComplete(Mode: Enum "BCSF Finance Mode"; RefinedNo: Code[20]; RefinedGroup: Code[20])
  var
    Account: Record "G/L Account";
    GeneralSetup: Record "General Posting Setup";
    VATSetup: Record "VAT Posting Setup";
    TempDiff: Record "BCSF Setup Diff" temporary;
    ChartData: Codeunit "BCSF Chart Data Mgt";
    PostingSetup: Codeunit "BCSF Posting Setup Mgt";
    ExistedBefore: Boolean;
    GeneralCount: Integer;
    VATCount: Integer;
    AccountCount: Integer;
  begin
    CreateFoundation(Mode);
    ExistedBefore := Account.Get(RefinedNo);
    PostingSetup.EnsureGroups(Mode, true);
    ChartData.SyncChart(Mode, 'INLAND' + Suffix(Mode), 'DIENST' + Suffix(Mode), 'ERM' + Suffix(Mode), 'NULL' + Suffix(Mode), 'FREI' + Suffix(Mode), 'OHNE' + Suffix(Mode), true, TempDiff);
    PostingSetup.CompleteExisting(Mode);
    GeneralCount := GeneralSetup.Count();
    VATCount := VATSetup.Count();
    AccountCount := Account.Count();

    Assert(GeneralSetup.Get('INLAND' + Suffix(Mode), 'RAUMKOSTEN' + Suffix(Mode)), 'The general posting matrix for a new product group is missing.');
    Assert(GeneralSetup.Get('', 'KFZ' + Suffix(Mode)), 'The blank business group row is missing.');
    Assert(VATSetup.Get('IGE' + Suffix(Mode), 'INLAND' + Suffix(Mode)), 'The intra-community acquisition row is missing.');
    Assert(VATSetup."VAT Calculation Type" = VATSetup."VAT Calculation Type"::"Reverse Charge VAT", 'An acquisition uses reverse charge.');
    Assert(VATSetup."Reverse Chrg. VAT Acc." <> '', 'Reverse charge needs its account.');
    Assert(VATSetup.Get('13B' + Suffix(Mode), 'INLAND' + Suffix(Mode)), 'The section 13b row is missing.');
    Assert(VATSetup.Get('EU' + Suffix(Mode), 'FREI' + Suffix(Mode)), 'The tax-free intra-community delivery row is missing.');
    Assert(VATSetup."VAT %" = 0, 'A tax-free delivery has 0 %.');
    if not ExistedBefore then begin
      Account.Get(RefinedNo);
      Assert(Account."Gen. Prod. Posting Group" = RefinedGroup, 'A chart account must be assigned to its product group: ' + RefinedNo);
    end;

    PostingSetup.CompleteExisting(Mode);
    Assert(GeneralSetup.Count() = GeneralCount, 'A second run must not create general posting setup rows.');
    Assert(VATSetup.Count() = VATCount, 'A second run must not create VAT posting setup rows.');
    Assert(Account.Count() = AccountCount, 'A second run must not create accounts.');
  end;

  local procedure Suffix(Mode: Enum "BCSF Finance Mode"): Text
  begin
    if Mode = Mode::SKR03 then
      exit('03');
    exit('04');
  end;

  local procedure CreateFoundation(Mode: Enum "BCSF Finance Mode")
  var
    GenBusiness: Record "Gen. Business Posting Group";
    GenProduct: Record "Gen. Product Posting Group";
    VATBusiness: Record "VAT Business Posting Group";
    VATProduct: Record "VAT Product Posting Group";
    Businesses: List of [Text];
    Products: List of [Text];
    Business: Text;
    Product: Text;
    Domestic: Code[20];
  begin
    // The group codes of the extended finance package (domestic 19 %, services, reduced, zero rate) without the package itself.
    Domestic := CopyStr('INLAND' + Suffix(Mode), 1, 20);
    Businesses.AddRange('INLAND', 'EU', 'DRITT');
    foreach Business in Businesses do begin
      if not VATBusiness.Get(CopyStr(Business + Suffix(Mode), 1, 20)) then begin
        VATBusiness.Init();
        VATBusiness.Code := CopyStr(Business + Suffix(Mode), 1, 20);
        VATBusiness.Insert();
      end;
      if not GenBusiness.Get(CopyStr(Business + Suffix(Mode), 1, 20)) then begin
        GenBusiness.Init();
        GenBusiness.Code := CopyStr(Business + Suffix(Mode), 1, 20);
        GenBusiness."Def. VAT Bus. Posting Group" := CopyStr(Business + Suffix(Mode), 1, 20);
        GenBusiness."Auto Insert Default" := true;
        GenBusiness.Insert();
      end;
    end;
    Products.AddRange('INLAND', 'ERM', 'NULL');
    foreach Product in Products do
      if not VATProduct.Get(CopyStr(Product + Suffix(Mode), 1, 20)) then begin
        VATProduct.Init();
        VATProduct.Code := CopyStr(Product + Suffix(Mode), 1, 20);
        VATProduct.Insert();
      end;
    Clear(Products);
    Products.AddRange('INLAND', 'DIENST', 'ERM', 'NULL');
    foreach Product in Products do
      if not GenProduct.Get(CopyStr(Product + Suffix(Mode), 1, 20)) then begin
        GenProduct.Init();
        GenProduct.Code := CopyStr(Product + Suffix(Mode), 1, 20);
        if Product in ['INLAND', 'DIENST'] then
          GenProduct."Def. VAT Prod. Posting Group" := Domestic
        else
          GenProduct."Def. VAT Prod. Posting Group" := CopyStr(Product + Suffix(Mode), 1, 20);
        GenProduct."Auto Insert Default" := true;
        GenProduct.Insert();
      end;
  end;

  local procedure Assert(Condition: Boolean; MessageText: Text)
  begin
    if not Condition then
      Error(MessageText);
  end;
}
#endif
