#if BCSFTESTS
namespace BCScenarioFactory.Finance.Tests;

using BCScenarioFactory.Core;
using BCScenarioFactory.Finance;
using BCScenarioFactory.SetupManager;
using Microsoft.Finance.GeneralLedger.Account;
using Microsoft.Finance.GeneralLedger.Setup;
using Microsoft.Finance.VAT.Setup;

/// <summary>SF-061: packaged DATEV chart data (SKR03 / SKR04) and its idempotent application. Not executed locally (no BC test run available).</summary>
codeunit 90701 "BCSF Chart Tests"
{
  Subtype = Test;

  [Test]
  procedure ChartDataSKR03IsConsistent()
  begin
    CheckChartData("BCSF Finance Mode"::SKR03, '3106;4710;4730;1400');
  end;

  [Test]
  procedure ChartDataSKR04IsConsistent()
  begin
    CheckChartData("BCSF Finance Mode"::SKR04, '5906;6740;1200');
  end;

  [Test]
  procedure SyncChartSKR03IsIdempotentAndKeepsExistingAccounts()
  begin
    CheckSync("BCSF Finance Mode"::SKR03, '4710');
  end;

  [Test]
  procedure SyncChartSKR04IsIdempotentAndKeepsExistingAccounts()
  begin
    CheckSync("BCSF Finance Mode"::SKR04, '6740');
  end;

  local procedure CheckChartData(Mode: Enum "BCSF Finance Mode"; RequiredNumbers: Text)
  var
    ChartData: Codeunit "BCSF Chart Data Mgt";
    Lines: List of [Text];
    Fields: List of [Text];
    Numbers: List of [Text];
    Line: Text;
    Required: Text;
  begin
    ChartData.GetChartRows(Mode, Lines);
    Assert(Lines.Count() >= 1000, 'The chart must contain far more accounts than the former subset.');
    foreach Line in Lines do begin
      Fields := Line.Split(';');
      Assert(Fields.Count() = 8, 'Each chart row has eight fields.');
      Assert(not Numbers.Contains(Fields.Get(1)), 'Account numbers must be unique.');
      Numbers.Add(Fields.Get(1));
      Assert(StrLen(Fields.Get(1)) = 4, 'DATEV account numbers have four digits.');
      Assert((StrLen(Fields.Get(2)) > 0) and (StrLen(Fields.Get(2)) <= 100), 'The name must fit the G/L account name.');
      if Fields.Get(3) = 'S' then
        Assert(Fields.Get(6) = '0', 'Collective accounts must not allow direct posting.');
      if Fields.Get(7) <> '' then
        Assert(Fields.Get(6) = '1', 'Only directly postable accounts carry a posting link.');
      if Fields.Get(8) <> '' then
        Assert((Fields.Get(6) = '0') and (Fields.Get(7) = ''), 'Protected accounts must be blocked for direct posting and carry no link.');
    end;
    foreach Required in RequiredNumbers.Split(';') do
      Assert(Numbers.Contains(Required), 'A required account of the DATEV chart is missing: ' + Required);
  end;

  local procedure CheckSync(Mode: Enum "BCSF Finance Mode"; PreexistingNo: Code[20])
  var
    Account: Record "G/L Account";
    TempDiff: Record "BCSF Setup Diff" temporary;
    ChartData: Codeunit "BCSF Chart Data Mgt";
    Lines: List of [Text];
    Fields: List of [Text];
    Before: List of [Text];
    Line: Text;
    PreexistingName: Text[100];
    PreexistingDirect: Boolean;
    CountAfterFirst: Integer;
  begin
    CreateTestGroups();
    // A chart number that is already used must stay exactly as it is.
    if not Account.Get(PreexistingNo) then begin
      Account.Init();
      Account."No." := PreexistingNo;
      Account.Name := 'Preexisting account';
      Account."Account Type" := Account."Account Type"::Posting;
      Account."Direct Posting" := false;
      Account.Insert();
    end;
    PreexistingName := Account.Name;
    PreexistingDirect := Account."Direct Posting";
    ChartData.GetChartRows(Mode, Lines);
    foreach Line in Lines do begin
      Fields := Line.Split(';');
      if Account.Get(CopyStr(Fields.Get(1), 1, MaxStrLen(Account."No."))) then
        Before.Add(Fields.Get(1));
    end;

    ChartData.SyncChart(Mode, 'SFTEST', 'SFTESTD', 'SFTEST7', 'SFTEST0', 'SFTESTF', 'SFTESTN', true, TempDiff);
    CountAfterFirst := Account.Count();
    ChartData.SyncChart(Mode, 'SFTEST', 'SFTESTD', 'SFTEST7', 'SFTEST0', 'SFTESTF', 'SFTESTN', true, TempDiff);
    Assert(Account.Count() = CountAfterFirst, 'A second run must not create accounts.');

    Account.Get(PreexistingNo);
    Assert(Account.Name = PreexistingName, 'An existing account name must not change.');
    Assert(Account."Direct Posting" = PreexistingDirect, 'An existing account must keep its direct posting setting.');

    foreach Line in Lines do begin
      Fields := Line.Split(';');
      Account.Get(CopyStr(Fields.Get(1), 1, MaxStrLen(Account."No.")));
      if not Before.Contains(Fields.Get(1)) then begin
        Assert(Account."Account Type" = Account."Account Type"::Posting, 'Chart accounts are posting accounts.');
        Assert(Account."Direct Posting" = (Fields.Get(6) = '1'), 'Direct posting must follow the chart data: ' + Fields.Get(1));
        if Fields.Get(7) <> '' then begin
          Assert(Account."Gen. Prod. Posting Group" <> '', 'A linked account needs a general product posting group: ' + Fields.Get(1));
          Assert(Account."VAT Prod. Posting Group" <> '', 'A linked account needs a VAT product posting group: ' + Fields.Get(1));
          if Fields.Get(7).StartsWith('S') then
            Assert(Account."Gen. Posting Type" = Account."Gen. Posting Type"::Sale, 'Revenue accounts are sales accounts: ' + Fields.Get(1))
          else
            Assert(Account."Gen. Posting Type" = Account."Gen. Posting Type"::Purchase, 'Expense accounts are purchase accounts: ' + Fields.Get(1));
        end;
      end;
    end;
  end;

  local procedure CreateTestGroups()
  var
    VATBusiness: Record "VAT Business Posting Group";
    VATProduct: Record "VAT Product Posting Group";
    GenBusiness: Record "Gen. Business Posting Group";
    GenProduct: Record "Gen. Product Posting Group";
  begin
    VATBusiness.Init();
    VATBusiness.Code := 'SFTEST';
    VATBusiness.Insert();
    GenBusiness.Init();
    GenBusiness.Code := 'SFTEST';
    GenBusiness."Def. VAT Bus. Posting Group" := 'SFTEST';
    GenBusiness."Auto Insert Default" := true;
    GenBusiness.Insert();
    CreateProductGroups('SFTEST', 'SFTEST', 19, VATProduct, GenProduct);
    CreateProductGroups('SFTESTD', 'SFTEST', 19, VATProduct, GenProduct);
    CreateProductGroups('SFTEST7', 'SFTEST7', 7, VATProduct, GenProduct);
    CreateProductGroups('SFTEST0', 'SFTEST0', 0, VATProduct, GenProduct);
    CreateProductGroups('SFTESTF', 'SFTESTF', 0, VATProduct, GenProduct);
    CreateProductGroups('SFTESTN', 'SFTESTN', 0, VATProduct, GenProduct);
  end;

  local procedure CreateProductGroups(GenCode: Code[20]; VATCode: Code[20]; Rate: Decimal; var VATProduct: Record "VAT Product Posting Group"; var GenProduct: Record "Gen. Product Posting Group")
  var
    VATSetup: Record "VAT Posting Setup";
  begin
    if not VATProduct.Get(VATCode) then begin
      VATProduct.Init();
      VATProduct.Code := VATCode;
      VATProduct.Insert();
      VATSetup.Init();
      VATSetup."VAT Bus. Posting Group" := 'SFTEST';
      VATSetup."VAT Prod. Posting Group" := VATCode;
      VATSetup."VAT %" := Rate;
      VATSetup."VAT Identifier" := CopyStr(VATCode, 1, MaxStrLen(VATSetup."VAT Identifier"));
      VATSetup.Insert();
    end;
    GenProduct.Init();
    GenProduct.Code := GenCode;
    GenProduct."Def. VAT Prod. Posting Group" := VATCode;
    GenProduct."Auto Insert Default" := true;
    GenProduct.Insert();
  end;

  local procedure Assert(Condition: Boolean; MessageText: Text)
  begin
    if not Condition then
      Error(MessageText);
  end;
}
#endif
