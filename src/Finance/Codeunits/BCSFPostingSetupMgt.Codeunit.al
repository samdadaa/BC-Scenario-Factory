namespace BCScenarioFactory.Finance;

using BCScenarioFactory.Core;
using BCScenarioFactory.SetupManager;
using Microsoft.Bank.BankAccount;
using Microsoft.Finance.Currency;
using Microsoft.Finance.GeneralLedger.Account;
using Microsoft.Finance.GeneralLedger.Setup;
using Microsoft.Finance.VAT.Setup;
using Microsoft.Inventory.Item;
using Microsoft.Purchases.Vendor;
using Microsoft.Sales.Customer;

/// <summary>
/// SCF-FIN / SF-062: completes the posting groups, G/L account links, VAT posting matrix and general posting matrix of an
/// SKR03/SKR04 test company. The account assignment is data driven (Resources/Charts/PostingSetup.csv, see docs/POSTING_SETUP.md);
/// the G/L accounts themselves come from the packaged DATEV chart. Only missing records are inserted; existing records that differ
/// are kept and counted. Empty fields of partner posting groups and currencies are filled; nothing is overwritten.
/// </summary>
codeunit 90410 "BCSF Posting Setup Mgt"
{
  Access = Internal;

  /// <summary>Creates only the posting groups. They must exist before accounts that refer to them are created.</summary>
  internal procedure EnsureGroups(Mode: Enum "BCSF Finance Mode"; Write: Boolean)
  var
    Rows: List of [Text];
  begin
    Initialize(Mode, Write);
    LoadRows(Rows);
    CompleteGroups(Rows);
  end;

  /// <summary>
  /// Checks (Write = false) or applies (Write = true) the missing posting setup and appends one summary finding.
  /// Applying during the initial generation is strict: a missing account, group or matrix row stops the initialization with a clear message.
  /// </summary>
  internal procedure Complete(Mode: Enum "BCSF Finance Mode"; Write: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
  begin
    Run(Mode, Write, Write, TempDiff);
  end;

  local procedure Run(Mode: Enum "BCSF Finance Mode"; Write: Boolean; Strict: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
  var
    Rows: List of [Text];
  begin
    Initialize(Mode, Write);
    LoadRows(Rows);
    // Dependency order: posting groups, G/L accounts, VAT matrix, general matrix, partner/bank/currency groups.
    CompleteGroups(Rows);
    RefineAccounts(Rows);
    CompleteVATMatrix(Rows);
    CompleteGeneralMatrix(Rows);
    CompletePartnerGroups(Rows);
    CompleteBankGroups(Rows);
    CompleteCurrencies(Rows);
    // The read only validation belongs to the preview; it needs a finished setup, so it waits while records are still pending.
    if not Write and (CreatedCount = 0) then
      ValidateSetup(Rows);
    if Strict then begin
      // Dependent data (master data, documents) is generated only on a consistent setup.
      ValidateStructure(Rows);
      if HardIssueCount > 0 then begin
        Error(SetupInvalidErr, HardIssueCount, JoinIssues());
      end;
    end;
    AddSummary(TempDiff);
  end;

  /// <summary>Unattended completion for companies that were initialized before (no UI, never raises setup errors).</summary>
  internal procedure CompleteExisting(Mode: Enum "BCSF Finance Mode")
  var
    TempDiff: Record "BCSF Setup Diff" temporary;
  begin
    Run(Mode, true, false, TempDiff);
  end;

  /// <summary>Returns the data lines of the central posting setup resource for checks and tests.</summary>
  internal procedure GetSetupRows(var Rows: List of [Text])
  begin
    LoadRows(Rows);
  end;

  local procedure Initialize(Mode: Enum "BCSF Finance Mode"; Write: Boolean)
  var
    ChartData: Codeunit "BCSF Chart Data Mgt";
    FinanceMgt: Codeunit "BCSF Finance Package Mgt";
    Line: Text;
    Fields: List of [Text];
  begin
    CurrentMode := Mode;
    WriteMode := Write;
    Domestic := FinanceMgt.GetTestPostingGroup(Mode);
    Suffix := CopyStr(Domestic, StrLen(Domestic) - 1, 2);
    CreatedCount := 0;
    ExistingCount := 0;
    KeptCount := 0;
    FailedCount := 0;
    CheckedCount := 0;
    IssueCount := 0;
    HardIssueCount := 0;
    Clear(Problems);
    Clear(Issues);
    Clear(Unclassified);
    Clear(UsableCache);
    Clear(PermissionCache);
    Clear(ChartNumbers);
    Clear(PackageNumbers);
    Clear(ChartLines);
    ChartData.GetChartRows(Mode, ChartLines);
    foreach Line in ChartLines do begin
      Fields := Line.Split(';');
      ChartNumbers.Set(CopyStr(Fields.Get(1), 1, 20), true);
    end;
    FinanceMgt.GetPackageAccountNos(Mode, PackageNumbers);
  end;

  local procedure LoadRows(var Rows: List of [Text])
  var
    Content: InStream;
    Line: Text;
    Header: Text;
    Declared: Integer;
  begin
    Clear(Rows);
    NavApp.GetResource('Charts/PostingSetup.csv', Content, TextEncoding::UTF8);
    while not Content.EOS() do begin
      Content.ReadText(Line);
      if Line <> '' then
        if Header = '' then
          Header := Line
        else
          Rows.Add(Line);
    end;
    if not Header.StartsWith('#BCSF-POSTING;format=1;rows=') then
      Error(DataErr);
    if not Evaluate(Declared, CopyStr(Header, StrLen('#BCSF-POSTING;format=1;rows=') + 1)) then
      Error(DataErr);
    if Declared <> Rows.Count() then
      Error(DataErr);
  end;

  // ---------------------------------------------------------------- posting groups

  local procedure CompleteGroups(Rows: List of [Text])
  var
    Row: Text;
    Fields: List of [Text];
  begin
    foreach Row in Rows do begin
      Fields := Row.Split(';');
      case Fields.Get(1) of
        'VATBUS':
          EnsureVATBusiness(GroupCode(Fields.Get(2)), Describe(Fields.Get(3), Fields.Get(4)));
        'VATPROD':
          EnsureVATProduct(GroupCode(Fields.Get(2)), Describe(Fields.Get(3), Fields.Get(4)));
      end;
    end;
    foreach Row in Rows do begin
      Fields := Row.Split(';');
      if Fields.Get(1) = 'GROUP' then
        EnsureGenProduct(GroupCode(Fields.Get(2)), Describe(Fields.Get(4), Fields.Get(5)), RateGroup(Fields.Get(3)));
    end;
  end;

  local procedure EnsureVATBusiness(CodeValue: Code[20]; Description: Text[100])
  var
    Group: Record "VAT Business Posting Group";
  begin
    if Group.Get(CodeValue) then begin
      ExistingCount += 1;
      exit;
    end;
    if not CanInsert(Database::"VAT Business Posting Group") then begin
      Fail(StrSubstNo(NoPermissionLbl, Group.TableCaption(), CodeValue));
      exit;
    end;
    CreatedCount += 1;
    if not WriteMode then
      exit;
    Group.Init();
    Group.Code := CodeValue;
    Group.Description := Description;
    Group.Insert(true);
  end;

  local procedure EnsureVATProduct(CodeValue: Code[20]; Description: Text[100])
  var
    Group: Record "VAT Product Posting Group";
  begin
    if Group.Get(CodeValue) then begin
      ExistingCount += 1;
      exit;
    end;
    if not CanInsert(Database::"VAT Product Posting Group") then begin
      Fail(StrSubstNo(NoPermissionLbl, Group.TableCaption(), CodeValue));
      exit;
    end;
    CreatedCount += 1;
    if not WriteMode then
      exit;
    Group.Init();
    Group.Code := CodeValue;
    Group.Description := Description;
    Group.Insert(true);
  end;

  local procedure EnsureGenProduct(CodeValue: Code[20]; Description: Text[100]; DefaultVATProduct: Code[20])
  var
    Group: Record "Gen. Product Posting Group";
  begin
    if Group.Get(CodeValue) then begin
      ExistingCount += 1;
      exit;
    end;
    if not CanInsert(Database::"Gen. Product Posting Group") then begin
      Fail(StrSubstNo(NoPermissionLbl, Group.TableCaption(), CodeValue));
      exit;
    end;
    CreatedCount += 1;
    if not WriteMode then
      exit;
    Group.Init();
    Group.Code := CodeValue;
    Group.Description := Description;
    Group."Def. VAT Prod. Posting Group" := DefaultVATProduct;
    Group."Auto Insert Default" := true;
    Group.Insert(true);
  end;

  // ---------------------------------------------------------------- G/L account links

  /// <summary>Assigns the purchase side accounts of the chart to their product posting group by the central range rules.</summary>
  local procedure RefineAccounts(Rows: List of [Text])
  var
    Account: Record "G/L Account";
    Rules: List of [Text];
    Line: Text;
    Fields: List of [Text];
    RuleKey: Text;
    AccountNo: Code[20];
    Target: Code[20];
  begin
    CollectRules(Rows, Rules);
    foreach Line in ChartLines do begin
      Fields := Line.Split(';');
      if Fields.Get(7).StartsWith('P') then begin
        AccountNo := CopyStr(Fields.Get(1), 1, MaxStrLen(Account."No."));
        RuleKey := FindRule(Rules, AccountNo);
        if RuleKey = '' then
          Unclassified.Add(AccountNo)
        else
          if RuleKey = '-' then
            ExistingCount += 1
          else begin
            Target := TargetGroup(RuleKey, Fields.Get(7));
            RefineAccount(AccountNo, Target);
          end;
      end;
    end;
  end;

  local procedure RefineAccount(AccountNo: Code[20]; Target: Code[20])
  var
    Account: Record "G/L Account";
    Group: Record "Gen. Product Posting Group";
  begin
    if not Account.Get(AccountNo) then begin
      // Not created yet: the preview counts the pending assignment, the written run finds the account created by the chart sync.
      if not WriteMode then
        CreatedCount += 1;
      exit;
    end;
    if Account."Gen. Prod. Posting Group" = Target then begin
      ExistingCount += 1;
      exit;
    end;
    // Only the unchanged generator default of an earlier version is refined; manual setup and package accounts stay as they are.
    if (Account."Account Type" <> Account."Account Type"::Posting) or not Account."Direct Posting" or
       (Account."Gen. Posting Type" <> Account."Gen. Posting Type"::Purchase) or PackageNumbers.Contains(AccountNo) or not IsGeneratorDefault(Account) then begin
      KeptCount += 1;
      exit;
    end;
    if not CanWrite(Database::"G/L Account", false) then begin
      Fail(StrSubstNo(NoPermissionLbl, Account.TableCaption(), AccountNo));
      exit;
    end;
    if WriteMode and not Group.Get(Target) then begin
      Fail(StrSubstNo(MissingGroupLbl, Target, AccountNo));
      exit;
    end;
    CreatedCount += 1;
    if not WriteMode then
      exit;
    Account."Gen. Prod. Posting Group" := Target;
    Account.Modify(true);
  end;

  local procedure IsGeneratorDefault(var Account: Record "G/L Account"): Boolean
  begin
    if (Account."Gen. Prod. Posting Group" = GroupCode('DIENST')) and (Account."VAT Prod. Posting Group" = Domestic) then
      exit(true);
    if (Account."Gen. Prod. Posting Group" = GroupCode('ERM')) and (Account."VAT Prod. Posting Group" = GroupCode('ERM')) then
      exit(true);
    exit((Account."Gen. Prod. Posting Group" = GroupCode('NULL')) and
      (Account."VAT Prod. Posting Group" in [GroupCode('NULL'), GroupCode('FREI'), GroupCode('OHNE')]));
  end;

  local procedure CollectRules(Rows: List of [Text]; var Rules: List of [Text])
  var
    Row: Text;
    Fields: List of [Text];
  begin
    foreach Row in Rows do begin
      Fields := Row.Split(';');
      if (Fields.Get(1) = 'RANGE') and (Fields.Get(2) = ChartKey()) then
        Rules.Add(Fields.Get(3) + ';' + Fields.Get(4) + ';' + Fields.Get(5));
    end;
  end;

  local procedure FindRule(Rules: List of [Text]; AccountNo: Code[20]): Text
  var
    Rule: Text;
    Fields: List of [Text];
    Number: Integer;
    FromNo: Integer;
    ToNo: Integer;
  begin
    if not Evaluate(Number, AccountNo) then
      exit('');
    foreach Rule in Rules do begin
      Fields := Rule.Split(';');
      Evaluate(FromNo, Fields.Get(1));
      Evaluate(ToNo, Fields.Get(2));
      if (Number >= FromNo) and (Number <= ToNo) then
        exit(Fields.Get(3));
    end;
    exit('');
  end;

  /// <summary>WAREN reuses the rate groups of the package (19 % goods group, reduced and zero rate group); all other keys are product groups of their own.</summary>
  local procedure TargetGroup(RuleKey: Text; Link: Text): Code[20]
  begin
    if RuleKey <> 'WAREN' then
      exit(GroupCode(RuleKey));
    case Link of
      'P7':
        exit(GroupCode('ERM'));
      'P0', 'PF', 'PN':
        exit(GroupCode('NULL'));
    end;
    exit(Domestic);
  end;

  // ---------------------------------------------------------------- VAT matrix

  local procedure CompleteVATMatrix(Rows: List of [Text])
  var
    Row: Text;
    Fields: List of [Text];
  begin
    foreach Row in Rows do begin
      Fields := Row.Split(';');
      if Fields.Get(1) = 'VATROW' then
        EnsureVATRow(Fields);
    end;
  end;

  local procedure EnsureVATRow(Fields: List of [Text])
  var
    Setup: Record "VAT Posting Setup";
    VATBusiness: Record "VAT Business Posting Group";
    VATProduct: Record "VAT Product Posting Group";
    BusinessCode: Code[20];
    ProductCode: Code[20];
    Percent: Decimal;
    PurchaseAccount: Code[20];
    SalesAccount: Code[20];
    ReverseAccount: Code[20];
  begin
    BusinessCode := GroupCode(Fields.Get(2));
    ProductCode := GroupCode(Fields.Get(3));
    if Setup.Get(BusinessCode, ProductCode) then begin
      ExistingCount += 1;
      exit;
    end;
    PurchaseAccount := Pick(Fields.Get(9));
    SalesAccount := Pick(Fields.Get(10));
    ReverseAccount := Pick(Fields.Get(11));
    if not AllUsable(PurchaseAccount, SalesAccount, ReverseAccount) then begin
      Fail(StrSubstNo(MissingAccountLbl, StrSubstNo('%1/%2', BusinessCode, ProductCode)));
      exit;
    end;
    if WriteMode and not (VATBusiness.Get(BusinessCode) and VATProduct.Get(ProductCode)) then begin
      Fail(StrSubstNo(MissingGroupLbl, StrSubstNo('%1/%2', BusinessCode, ProductCode), ''));
      exit;
    end;
    if not CanInsert(Database::"VAT Posting Setup") then begin
      Fail(StrSubstNo(NoPermissionLbl, Setup.TableCaption(), StrSubstNo('%1/%2', BusinessCode, ProductCode)));
      exit;
    end;
    CreatedCount += 1;
    if not WriteMode then
      exit;
    Evaluate(Percent, Fields.Get(5));
    Setup.Init();
    Setup."VAT Bus. Posting Group" := BusinessCode;
    Setup."VAT Prod. Posting Group" := ProductCode;
    case Fields.Get(4) of
      'R':
        Setup."VAT Calculation Type" := Setup."VAT Calculation Type"::"Reverse Charge VAT";
      'F':
        // Import VAT of a customs invoice: the whole line amount is deductible VAT on the import VAT account.
        Setup."VAT Calculation Type" := Setup."VAT Calculation Type"::"Full VAT";
      else
        Setup."VAT Calculation Type" := Setup."VAT Calculation Type"::"Normal VAT";
    end;
    Setup."VAT %" := Percent;
    Setup."VAT Identifier" := CopyStr(Fields.Get(6), 1, MaxStrLen(Setup."VAT Identifier"));
    Setup."Tax Category" := CopyStr(Fields.Get(7), 1, MaxStrLen(Setup."Tax Category"));
    Setup."EU Service" := Fields.Get(8) = '1';
    Setup."Purchase VAT Account" := PurchaseAccount;
    Setup."Sales VAT Account" := SalesAccount;
    Setup."Reverse Chrg. VAT Acc." := ReverseAccount;
    Setup.Insert(true);
  end;

  // ---------------------------------------------------------------- general posting matrix

  local procedure CompleteGeneralMatrix(Rows: List of [Text])
  var
    Row: Text;
    Fields: List of [Text];
    Discounts: List of [Text];
    Groups: List of [List of [Text]];
    Group: List of [Text];
    Businesses: List of [Code[20]];
    Business: Code[20];
  begin
    foreach Row in Rows do begin
      Fields := Row.Split(';');
      case Fields.Get(1) of
        'DISC':
          Discounts := Row.Split(';');
        'GROUP':
          Groups.Add(Row.Split(';'));
      end;
    end;
    if Discounts.Count() = 0 then
      exit;
    Businesses.Add(Domestic);
    Businesses.Add(GroupCode('EU'));
    Businesses.Add(GroupCode('DRITT'));
    Businesses.Add('');
    foreach Business in Businesses do
      foreach Group in Groups do
        EnsureGeneralRow(Business, GroupCode(Group.Get(2)), Group, Discounts);
  end;

  local procedure EnsureGeneralRow(BusinessCode: Code[20]; ProductCode: Code[20]; Group: List of [Text]; Discounts: List of [Text])
  var
    Setup: Record "General Posting Setup";
    Base: Record "General Posting Setup";
    GenProduct: Record "Gen. Product Posting Group";
    PurchaseAccount: Code[20];
    SalesAccount: Code[20];
    DiscountAccount: Code[20];
    Identifier: Text;
  begin
    if Setup.Get(BusinessCode, ProductCode) then begin
      ExistingCount += 1;
      exit;
    end;
    Identifier := StrSubstNo('%1/%2', BusinessCode, ProductCode);
    PurchaseAccount := Pick(Group.Get(7));
    SalesAccount := Pick(Group.Get(8));
    if not (AllUsable(PurchaseAccount, SalesAccount, '') and IsLinked(PurchaseAccount)) then begin
      Fail(StrSubstNo(MissingAccountLbl, Identifier));
      exit;
    end;
    if (SalesAccount <> '') and not IsLinked(SalesAccount) then begin
      Fail(StrSubstNo(MissingAccountLbl, Identifier));
      exit;
    end;
    if WriteMode and not GenProduct.Get(ProductCode) then begin
      Fail(StrSubstNo(MissingGroupLbl, ProductCode, ''));
      exit;
    end;
    if not CanInsert(Database::"General Posting Setup") then begin
      Fail(StrSubstNo(NoPermissionLbl, Setup.TableCaption(), Identifier));
      exit;
    end;
    CreatedCount += 1;
    if not WriteMode then
      exit;
    Setup.Init();
    Setup."Gen. Bus. Posting Group" := BusinessCode;
    Setup."Gen. Prod. Posting Group" := ProductCode;
    Setup."Purch. Account" := PurchaseAccount;
    Setup."Purch. Credit Memo Account" := PurchaseAccount;
    // Goods like groups discount to the received-discount account, expense groups to their own account.
    DiscountAccount := PurchaseAccount;
    if Group.Get(6) = '1' then
      DiscountAccount := UsableOrBlank(Pick(Discounts.Get(4)), PurchaseAccount);
    Setup."Purch. Line Disc. Account" := DiscountAccount;
    Setup."Purch. Inv. Disc. Account" := DiscountAccount;
    Setup."Purch. Pmt. Disc. Credit Acc." := UsableOrBlank(Pick(Discounts.Get(6)), '');
    Setup."Purch. Pmt. Disc. Debit Acc." := UsableOrBlank(Pick(Discounts.Get(6)), '');
    Setup."Purch. Pmt. Tol. Debit Acc." := UsableOrBlank(Pick(Discounts.Get(8)), '');
    Setup."Purch. Pmt. Tol. Credit Acc." := UsableOrBlank(Pick(Discounts.Get(8)), '');
    Setup."Purch. Prepayments Account" := UsableOrBlank(Pick(Discounts.Get(10)), '');
    if SalesAccount <> '' then begin
      Setup."Sales Account" := SalesAccount;
      Setup."Sales Credit Memo Account" := SalesAccount;
      Setup."Sales Line Disc. Account" := UsableOrBlank(Pick(Discounts.Get(3)), SalesAccount);
      Setup."Sales Inv. Disc. Account" := UsableOrBlank(Pick(Discounts.Get(3)), SalesAccount);
      Setup."Sales Pmt. Disc. Debit Acc." := UsableOrBlank(Pick(Discounts.Get(5)), '');
      Setup."Sales Pmt. Disc. Credit Acc." := UsableOrBlank(Pick(Discounts.Get(5)), '');
      Setup."Sales Pmt. Tol. Debit Acc." := UsableOrBlank(Pick(Discounts.Get(7)), '');
      Setup."Sales Pmt. Tol. Credit Acc." := UsableOrBlank(Pick(Discounts.Get(7)), '');
      Setup."Sales Prepayments Account" := UsableOrBlank(Pick(Discounts.Get(9)), '');
    end;
    // Inventory relevant groups take the cost, adjustment and interim accounts from the package row of the same business group.
    if (Group.Get(6) = '1') and Base.Get(BusinessCode, Domestic) then begin
      Setup."COGS Account" := Base."COGS Account";
      Setup."Inventory Adjmt. Account" := Base."Inventory Adjmt. Account";
      Setup."Direct Cost Applied Account" := PurchaseAccount;
      Setup."COGS Account (Interim)" := Base."COGS Account (Interim)";
      Setup."Invt. Accrual Acc. (Interim)" := Base."Invt. Accrual Acc. (Interim)";
    end;
    Setup.Insert(true);
  end;

  // ---------------------------------------------------------------- partner, bank and currency groups

  local procedure CompletePartnerGroups(Rows: List of [Text])
  var
    Customer: Record "Customer Posting Group";
    Vendor: Record "Vendor Posting Group";
    Row: Text;
    Fields: List of [Text];
    Discounts: List of [Text];
    Partner: List of [Text];
    Changed: Boolean;
    Rounding: Code[20];
  begin
    foreach Row in Rows do begin
      Fields := Row.Split(';');
      case Fields.Get(1) of
        'DISC':
          Discounts := Row.Split(';');
        'PARTNER':
          Partner := Row.Split(';');
      end;
    end;
    if (Discounts.Count() = 0) or (Partner.Count() = 0) then
      exit;
    Rounding := Pick(Partner.Get(2));
    if Customer.Get(Domestic) then begin
      FillIfEmpty(Customer."Payment Disc. Debit Acc.", Pick(Discounts.Get(5)), Changed);
      FillIfEmpty(Customer."Payment Disc. Credit Acc.", Pick(Discounts.Get(5)), Changed);
      FillIfEmpty(Customer."Payment Tolerance Debit Acc.", Pick(Discounts.Get(7)), Changed);
      FillIfEmpty(Customer."Payment Tolerance Credit Acc.", Pick(Discounts.Get(7)), Changed);
      FillIfEmpty(Customer."Invoice Rounding Account", Rounding, Changed);
      FillIfEmpty(Customer."Debit Rounding Account", Rounding, Changed);
      FillIfEmpty(Customer."Credit Rounding Account", Rounding, Changed);
      FillIfEmpty(Customer."Debit Curr. Appln. Rndg. Acc.", Rounding, Changed);
      FillIfEmpty(Customer."Credit Curr. Appln. Rndg. Acc.", Rounding, Changed);
      FillIfEmpty(Customer."Interest Account", Pick(Partner.Get(3)), Changed);
      SaveCustomerGroup(Customer, Changed);
    end;
    Clear(Changed);
    if Vendor.Get(Domestic) then begin
      FillIfEmpty(Vendor."Payment Disc. Debit Acc.", Pick(Discounts.Get(6)), Changed);
      FillIfEmpty(Vendor."Payment Disc. Credit Acc.", Pick(Discounts.Get(6)), Changed);
      FillIfEmpty(Vendor."Payment Tolerance Debit Acc.", Pick(Discounts.Get(8)), Changed);
      FillIfEmpty(Vendor."Payment Tolerance Credit Acc.", Pick(Discounts.Get(8)), Changed);
      FillIfEmpty(Vendor."Invoice Rounding Account", Rounding, Changed);
      FillIfEmpty(Vendor."Debit Rounding Account", Rounding, Changed);
      FillIfEmpty(Vendor."Credit Rounding Account", Rounding, Changed);
      FillIfEmpty(Vendor."Debit Curr. Appln. Rndg. Acc.", Rounding, Changed);
      FillIfEmpty(Vendor."Credit Curr. Appln. Rndg. Acc.", Rounding, Changed);
      SaveVendorGroup(Vendor, Changed);
    end;
  end;

  local procedure SaveCustomerGroup(var Customer: Record "Customer Posting Group"; Changed: Boolean)
  begin
    if not Changed then begin
      ExistingCount += 1;
      exit;
    end;
    if not CanWrite(Database::"Customer Posting Group", false) then begin
      Fail(StrSubstNo(NoPermissionLbl, Customer.TableCaption(), Customer.Code));
      exit;
    end;
    CreatedCount += 1;
    if WriteMode then
      Customer.Modify(true);
  end;

  local procedure SaveVendorGroup(var Vendor: Record "Vendor Posting Group"; Changed: Boolean)
  begin
    if not Changed then begin
      ExistingCount += 1;
      exit;
    end;
    if not CanWrite(Database::"Vendor Posting Group", false) then begin
      Fail(StrSubstNo(NoPermissionLbl, Vendor.TableCaption(), Vendor.Code));
      exit;
    end;
    CreatedCount += 1;
    if WriteMode then
      Vendor.Modify(true);
  end;

  local procedure CompleteBankGroups(Rows: List of [Text])
  var
    Group: Record "Bank Account Posting Group";
    Row: Text;
    Fields: List of [Text];
    CodeValue: Code[20];
    AccountNo: Code[20];
  begin
    foreach Row in Rows do begin
      Fields := Row.Split(';');
      if Fields.Get(1) = 'BANK' then begin
        CodeValue := GroupCode(Fields.Get(2));
        AccountNo := Pick(Fields.Get(5));
        if Group.Get(CodeValue) then
          ExistingCount += 1
        else
          if not IsUsable(AccountNo) then
            Fail(StrSubstNo(MissingAccountLbl, CodeValue))
          else
            if not CanInsert(Database::"Bank Account Posting Group") then
              Fail(StrSubstNo(NoPermissionLbl, Group.TableCaption(), CodeValue))
            else begin
              CreatedCount += 1;
              if WriteMode then begin
                Group.Init();
                Group.Code := CodeValue;
                Group."G/L Account No." := AccountNo;
                Group.Insert(true);
              end;
            end;
      end;
    end;
  end;

  /// <summary>Fills empty exchange rate difference accounts of existing currencies; filled accounts are never touched.</summary>
  local procedure CompleteCurrencies(Rows: List of [Text])
  var
    Currency: Record Currency;
    Row: Text;
    Fields: List of [Text];
    Partner: List of [Text];
    Gain: Code[20];
    Loss: Code[20];
    Rounding: Code[20];
    Changed: Boolean;
  begin
    foreach Row in Rows do begin
      Fields := Row.Split(';');
      if Fields.Get(1) = 'PARTNER' then
        Partner := Row.Split(';');
    end;
    if Partner.Count() = 0 then
      exit;
    Rounding := Pick(Partner.Get(2));
    Gain := Pick(Partner.Get(4));
    Loss := Pick(Partner.Get(5));
    if Currency.FindSet() then
      repeat
        Clear(Changed);
        FillIfEmpty(Currency."Unrealized Gains Acc.", Gain, Changed);
        FillIfEmpty(Currency."Realized Gains Acc.", Gain, Changed);
        FillIfEmpty(Currency."Unrealized Losses Acc.", Loss, Changed);
        FillIfEmpty(Currency."Realized Losses Acc.", Loss, Changed);
        FillIfEmpty(Currency."Realized G/L Gains Account", Gain, Changed);
        FillIfEmpty(Currency."Realized G/L Losses Account", Loss, Changed);
        FillIfEmpty(Currency."Residual Gains Account", Gain, Changed);
        FillIfEmpty(Currency."Residual Losses Account", Loss, Changed);
        FillIfEmpty(Currency."Conv. LCY Rndg. Debit Acc.", Rounding, Changed);
        FillIfEmpty(Currency."Conv. LCY Rndg. Credit Acc.", Rounding, Changed);
        if not Changed then
          ExistingCount += 1
        else
          if not CanWrite(Database::Currency, false) then
            Fail(StrSubstNo(NoPermissionLbl, Currency.TableCaption(), Currency.Code))
          else begin
            CreatedCount += 1;
            if WriteMode then
              Currency.Modify(true);
          end;
      until Currency.Next() = 0;
  end;

  local procedure FillIfEmpty(var Target: Code[20]; Value: Code[20]; var Changed: Boolean)
  begin
    if (Target = '') and (Value <> '') and IsUsable(Value) then begin
      Target := Value;
      Changed := true;
    end;
  end;

  // ---------------------------------------------------------------- validation

  /// <summary>Read only plausibility checks of the finished setup. Findings are reported, nothing is changed.</summary>
  local procedure ValidateSetup(Rows: List of [Text])
  begin
    ValidateStructure(Rows);
    CheckMasterData();
  end;

  local procedure ValidateStructure(Rows: List of [Text])
  begin
    CheckReferencedAccounts(Rows);
    CheckGroupsAndMatrices(Rows);
    CheckDirectPostingAccounts();
  end;

  local procedure JoinIssues(): Text
  var
    Item: Text;
    Result: Text;
  begin
    foreach Item in Issues do
      Result += Item + ' ';
    exit(Result);
  end;

  local procedure CheckReferencedAccounts(Rows: List of [Text])
  var
    Row: Text;
    Fields: List of [Text];
    Index: Integer;
    Value: Text;
  begin
    foreach Row in Rows do begin
      Fields := Row.Split(';');
      for Index := 2 to Fields.Count() do
        if (Fields.Get(1) in ['GROUP', 'VATROW', 'DISC', 'PARTNER', 'BANK']) and IsAccountColumn(Fields.Get(1), Index) then begin
          Value := Fields.Get(Index);
          if Value <> '' then begin
            CheckedCount += 1;
            if not IsUsable(Pick(Value)) then
              AddHardIssue(StrSubstNo(IssueAccountLbl, Pick(Value)));
          end;
        end;
    end;
  end;

  local procedure IsAccountColumn(Kind: Text; Index: Integer): Boolean
  begin
    case Kind of
      'GROUP':
        exit(Index in [7, 8]);
      'VATROW':
        exit(Index in [9, 10, 11]);
      'DISC':
        exit(true);
      'PARTNER':
        exit(true);
      'BANK':
        exit(Index = 5);
    end;
    exit(false);
  end;

  local procedure CheckGroupsAndMatrices(Rows: List of [Text])
  var
    VATBusiness: Record "VAT Business Posting Group";
    VATProduct: Record "VAT Product Posting Group";
    GenProduct: Record "Gen. Product Posting Group";
    VATSetup: Record "VAT Posting Setup";
    GeneralSetup: Record "General Posting Setup";
    Row: Text;
    Fields: List of [Text];
    Businesses: List of [Code[20]];
    Business: Code[20];
    Product: Code[20];
  begin
    Businesses.Add(Domestic);
    Businesses.Add(GroupCode('EU'));
    Businesses.Add(GroupCode('DRITT'));
    Businesses.Add('');
    foreach Row in Rows do begin
      Fields := Row.Split(';');
      case Fields.Get(1) of
        'VATBUS':
          begin
            CheckedCount += 1;
            if not VATBusiness.Get(GroupCode(Fields.Get(2))) then
              AddHardIssue(StrSubstNo(IssueGroupLbl, GroupCode(Fields.Get(2))));
          end;
        'VATPROD':
          begin
            CheckedCount += 1;
            if not VATProduct.Get(GroupCode(Fields.Get(2))) then
              AddHardIssue(StrSubstNo(IssueGroupLbl, GroupCode(Fields.Get(2))));
          end;
        'VATROW':
          begin
            CheckedCount += 1;
            if not VATSetup.Get(GroupCode(Fields.Get(2)), GroupCode(Fields.Get(3))) then
              AddHardIssue(StrSubstNo(IssueVATLbl, GroupCode(Fields.Get(2)), GroupCode(Fields.Get(3))));
          end;
        'GROUP':
          begin
            Product := GroupCode(Fields.Get(2));
            CheckedCount += 1;
            if not GenProduct.Get(Product) then
              AddHardIssue(StrSubstNo(IssueGroupLbl, Product))
            else
              foreach Business in Businesses do begin
                CheckedCount += 1;
                if not GeneralSetup.Get(Business, Product) then
                  AddHardIssue(StrSubstNo(IssueGeneralLbl, Business, Product));
              end;
          end;
      end;
    end;
  end;

  /// <summary>Every directly postable chart account with a posting link needs its groups and the matching matrix rows.</summary>
  local procedure CheckDirectPostingAccounts()
  var
    Account: Record "G/L Account";
    GeneralSetup: Record "General Posting Setup";
    VATSetup: Record "VAT Posting Setup";
    Line: Text;
    Fields: List of [Text];
    AccountNo: Code[20];
    ComboKey: Text;
    Seen: Dictionary of [Text, Boolean];
  begin
    foreach Line in ChartLines do begin
      Fields := Line.Split(';');
      AccountNo := CopyStr(Fields.Get(1), 1, MaxStrLen(Account."No."));
      if not Account.Get(AccountNo) then
        continue;
      if Account."Account Type" <> Account."Account Type"::Posting then
        continue;
      CheckedCount += 1;
      if (Fields.Get(8) in ['SYS', 'VAT', 'ARAP', 'INV', 'FA', 'VOR']) and Account."Direct Posting" then
        AddIssue(StrSubstNo(IssueProtectedLbl, AccountNo));
      if (Fields.Get(7) <> '') and Account."Direct Posting" then begin
        if (Account."Gen. Posting Type" = Account."Gen. Posting Type"::" ") or (Account."Gen. Bus. Posting Group" = '') or
           (Account."Gen. Prod. Posting Group" = '') or (Account."VAT Bus. Posting Group" = '') or (Account."VAT Prod. Posting Group" = '') then
          AddIssue(StrSubstNo(IssueLinkLbl, AccountNo))
        else begin
          if (Fields.Get(7).StartsWith('S') and (Account."Gen. Posting Type" <> Account."Gen. Posting Type"::Sale)) or
             (Fields.Get(7).StartsWith('P') and (Account."Gen. Posting Type" <> Account."Gen. Posting Type"::Purchase)) then
            AddIssue(StrSubstNo(IssueConflictLbl, AccountNo));
          ComboKey := Account."Gen. Bus. Posting Group" + '|' + Account."Gen. Prod. Posting Group" + '|' + Account."VAT Bus. Posting Group" + '|' + Account."VAT Prod. Posting Group";
          if not Seen.ContainsKey(ComboKey) then begin
            Seen.Add(ComboKey, true);
            if not GeneralSetup.Get(Account."Gen. Bus. Posting Group", Account."Gen. Prod. Posting Group") then
              AddHardIssue(StrSubstNo(IssueGeneralLbl, Account."Gen. Bus. Posting Group", Account."Gen. Prod. Posting Group"));
            if not VATSetup.Get(Account."VAT Bus. Posting Group", Account."VAT Prod. Posting Group") then
              AddHardIssue(StrSubstNo(IssueVATLbl, Account."VAT Bus. Posting Group", Account."VAT Prod. Posting Group"));
          end;
        end;
      end;
    end;
  end;

  /// <summary>Generated customers, vendors and items must use posting groups that have their matrix rows.</summary>
  local procedure CheckMasterData()
  var
    Customer: Record Customer;
    Vendor: Record Vendor;
    Item: Record Item;
    GeneralSetup: Record "General Posting Setup";
    VATSetup: Record "VAT Posting Setup";
    InventorySetup: Record "Inventory Posting Setup";
    CustomerGroup: Record "Customer Posting Group";
    VendorGroup: Record "Vendor Posting Group";
    GenBusinesses: Dictionary of [Code[20], Boolean];
    VATBusinesses: Dictionary of [Code[20], Boolean];
    Products: Dictionary of [Text, Boolean];
    Seen: Dictionary of [Text, Boolean];
    GenBusiness: Code[20];
    VATBusiness: Code[20];
    ProductKey: Text;
    Parts: List of [Text];
  begin
    Customer.SetLoadFields("Gen. Bus. Posting Group", "VAT Bus. Posting Group", "Customer Posting Group");
    if Customer.FindSet() then
      repeat
        if Customer."Gen. Bus. Posting Group" <> '' then
          GenBusinesses.Set(Customer."Gen. Bus. Posting Group", true);
        if Customer."VAT Bus. Posting Group" <> '' then
          VATBusinesses.Set(Customer."VAT Bus. Posting Group", true);
        if Customer."Customer Posting Group" <> '' then
          if not Seen.ContainsKey('C' + Customer."Customer Posting Group") then begin
            Seen.Add('C' + Customer."Customer Posting Group", true);
            CheckedCount += 1;
            if not CustomerGroup.Get(Customer."Customer Posting Group") then
              AddHardIssue(StrSubstNo(IssueGroupLbl, Customer."Customer Posting Group"));
          end;
      until Customer.Next() = 0;
    Vendor.SetLoadFields("Gen. Bus. Posting Group", "VAT Bus. Posting Group", "Vendor Posting Group");
    if Vendor.FindSet() then
      repeat
        if Vendor."Gen. Bus. Posting Group" <> '' then
          GenBusinesses.Set(Vendor."Gen. Bus. Posting Group", true);
        if Vendor."VAT Bus. Posting Group" <> '' then
          VATBusinesses.Set(Vendor."VAT Bus. Posting Group", true);
        if Vendor."Vendor Posting Group" <> '' then
          if not Seen.ContainsKey('V' + Vendor."Vendor Posting Group") then begin
            Seen.Add('V' + Vendor."Vendor Posting Group", true);
            CheckedCount += 1;
            if not VendorGroup.Get(Vendor."Vendor Posting Group") then
              AddHardIssue(StrSubstNo(IssueGroupLbl, Vendor."Vendor Posting Group"));
          end;
      until Vendor.Next() = 0;
    Item.SetLoadFields("Gen. Prod. Posting Group", "VAT Prod. Posting Group", "Inventory Posting Group");
    if Item.FindSet() then
      repeat
        ProductKey := Item."Gen. Prod. Posting Group" + '|' + Item."VAT Prod. Posting Group" + '|' + Item."Inventory Posting Group";
        if not Products.ContainsKey(ProductKey) then
          Products.Add(ProductKey, true);
      until Item.Next() = 0;
    foreach ProductKey in Products.Keys() do begin
      Parts := ProductKey.Split('|');
      CheckedCount += 1;
      if Parts.Get(3) <> '' then begin
        InventorySetup.SetRange("Invt. Posting Group Code", CopyStr(Parts.Get(3), 1, MaxStrLen(InventorySetup."Invt. Posting Group Code")));
        if InventorySetup.IsEmpty() then
          AddIssue(StrSubstNo(IssueInventoryLbl, Parts.Get(3)));
      end;
      if Parts.Get(1) <> '' then
        foreach GenBusiness in GenBusinesses.Keys() do
          if not GeneralSetup.Get(GenBusiness, CopyStr(Parts.Get(1), 1, MaxStrLen(GeneralSetup."Gen. Prod. Posting Group"))) then
            AddHardIssue(StrSubstNo(IssueGeneralLbl, GenBusiness, Parts.Get(1)));
      if Parts.Get(2) <> '' then
        foreach VATBusiness in VATBusinesses.Keys() do
          if not VATSetup.Get(VATBusiness, CopyStr(Parts.Get(2), 1, MaxStrLen(VATSetup."VAT Prod. Posting Group"))) then
            AddHardIssue(StrSubstNo(IssueVATLbl, VATBusiness, Parts.Get(2)));
    end;
  end;

  /// <summary>A missing account, group or matrix row: the generation of dependent data must not continue.</summary>
  local procedure AddHardIssue(Text: Text)
  begin
    HardIssueCount += 1;
    AddIssue(Text);
  end;

  local procedure AddIssue(Text: Text)
  begin
    IssueCount += 1;
    if Issues.Count() < 8 then
      if not Issues.Contains(Text) then
        Issues.Add(Text);
  end;

  // ---------------------------------------------------------------- summary

  local procedure AddSummary(var TempDiff: Record "BCSF Setup Diff" temporary)
  var
    SetupManager: Codeunit "BCSF Setup Manager";
    Detail: Text;
    Number: Text;
    Shown: Integer;
  begin
    SetupManager.AddFinding(TempDiff, SummaryRequirementLbl, false,
      StrSubstNo(SummaryLbl, CreatedCount, ExistingCount, KeptCount, FailedCount), SummaryActionLbl);
    if FailedCount > 0 then begin
      foreach Detail in Problems do
        Number += Detail + ' ';
      SetupManager.AddFinding(TempDiff, ProblemRequirementLbl, false, Number, ProblemActionLbl);
    end;
    if CheckedCount > 0 then begin
        Clear(Detail);
        foreach Number in Issues do
          Detail += Number + ' ';
        if IssueCount = 0 then
          SetupManager.AddFinding(TempDiff, ValidationRequirementLbl, false, StrSubstNo(ValidationOkLbl, CheckedCount), ValidationActionLbl)
        else
          SetupManager.AddFinding(TempDiff, ValidationRequirementLbl, false, StrSubstNo(ValidationIssuesLbl, IssueCount, CheckedCount, Detail), ValidationActionLbl);
      end;
    if Unclassified.Count() > 0 then begin
      Clear(Detail);
      foreach Number in Unclassified do
        if Shown < 15 then begin
          Detail += Number + ' ';
          Shown += 1;
        end;
      SetupManager.AddFinding(TempDiff, UnclassifiedRequirementLbl, false, StrSubstNo(UnclassifiedLbl, Unclassified.Count(), Detail), UnclassifiedActionLbl);
    end;
  end;

  // ---------------------------------------------------------------- helpers

  local procedure ChartKey(): Text
  begin
    if CurrentMode = CurrentMode::SKR03 then
      exit('SKR03');
    exit('SKR04');
  end;

  local procedure GroupCode(KeyName: Text): Code[20]
  begin
    exit(CopyStr(KeyName + Suffix, 1, 20));
  end;

  /// <summary>Default VAT product group of a general product group from its rate (19 = domestic goods group, 7 = reduced, 0 = zero rate).</summary>
  local procedure RateGroup(Rate: Text): Code[20]
  begin
    case Rate of
      '7':
        exit(GroupCode('ERM'));
      '0':
        exit(GroupCode('NULL'));
    end;
    exit(Domestic);
  end;

  /// <summary>Takes the SKR03 or SKR04 part of a "SKR03|SKR04" value.</summary>
  local procedure Pick(Value: Text): Code[20]
  var
    Parts: List of [Text];
  begin
    if Value = '' then
      exit('');
    Parts := Value.Split('|');
    if Parts.Count() < 2 then
      exit('');
    if CurrentMode = CurrentMode::SKR03 then
      exit(CopyStr(Parts.Get(1), 1, 20));
    exit(CopyStr(Parts.Get(2), 1, 20));
  end;

  local procedure UsableOrBlank(AccountNo: Code[20]; Fallback: Code[20]): Code[20]
  begin
    if IsUsable(AccountNo) then
      exit(AccountNo);
    exit(Fallback);
  end;

  local procedure AllUsable(First: Code[20]; Second: Code[20]; Third: Code[20]): Boolean
  begin
    exit(((First = '') or IsUsable(First)) and ((Second = '') or IsUsable(Second)) and ((Third = '') or IsUsable(Third)));
  end;

  /// <summary>A posting account that is not blocked. In a preview the accounts of the chart count as usable because they are created by the chart sync.</summary>
  local procedure IsUsable(AccountNo: Code[20]): Boolean
  var
    Account: Record "G/L Account";
    Result: Boolean;
  begin
    if AccountNo = '' then
      exit(false);
    if UsableCache.Get(AccountNo, Result) then
      exit(Result);
    if Account.Get(AccountNo) then
      Result := (Account."Account Type" = Account."Account Type"::Posting) and not Account.Blocked
    else
      Result := not WriteMode and ChartNumbers.ContainsKey(AccountNo);
    UsableCache.Add(AccountNo, Result);
    exit(Result);
  end;

  /// <summary>Accounts used by the sales and purchase side of the general matrix carry their own general product posting group.</summary>
  local procedure IsLinked(AccountNo: Code[20]): Boolean
  var
    Account: Record "G/L Account";
  begin
    if AccountNo = '' then
      exit(false);
    if not Account.Get(AccountNo) then
      exit(not WriteMode and ChartNumbers.ContainsKey(AccountNo));
    exit(Account."Gen. Prod. Posting Group" <> '');
  end;

  local procedure CanInsert(TableId: Integer): Boolean
  begin
    exit(CanWrite(TableId, true));
  end;

  local procedure CanWrite(TableId: Integer; InsertNew: Boolean): Boolean
  var
    FinanceMgt: Codeunit "BCSF Finance Package Mgt";
    CacheKey: Integer;
    Result: Boolean;
  begin
    CacheKey := TableId * 2;
    if InsertNew then
      CacheKey += 1;
    if PermissionCache.Get(CacheKey, Result) then
      exit(Result);
    Result := FinanceMgt.HasSetupWritePermission(TableId, InsertNew);
    PermissionCache.Add(CacheKey, Result);
    exit(Result);
  end;

  local procedure Fail(Detail: Text)
  begin
    FailedCount += 1;
    if Problems.Count() < 8 then
      Problems.Add(Detail);
  end;

  local procedure Describe(German: Text; English: Text): Text[100]
  begin
    case GlobalLanguage() of
      1031, 3079, 2055, 5127, 4103:
        exit(CopyStr(German, 1, 100));
    end;
    exit(CopyStr(English, 1, 100));
  end;

  var
    CurrentMode: Enum "BCSF Finance Mode";
    WriteMode: Boolean;
    Domestic: Code[20];
    Suffix: Code[2];
    CreatedCount: Integer;
    ExistingCount: Integer;
    KeptCount: Integer;
    FailedCount: Integer;
    CheckedCount: Integer;
    IssueCount: Integer;
    HardIssueCount: Integer;
    Problems: List of [Text];
    Issues: List of [Text];
    Unclassified: List of [Text];
    ChartLines: List of [Text];
    PackageNumbers: List of [Code[20]];
    ChartNumbers: Dictionary of [Code[20], Boolean];
    UsableCache: Dictionary of [Code[20], Boolean];
    PermissionCache: Dictionary of [Integer, Boolean];
    DataErr: Label 'The packaged posting setup data is missing or damaged. Reinstall the app.';
    NoPermissionLbl: Label 'No permission for %1 %2.', Comment = '%1 = table caption, %2 = record key';
    MissingGroupLbl: Label 'Posting group %1 does not exist. %2', Comment = '%1 = posting group, %2 = additional detail';
    MissingAccountLbl: Label 'Account missing or blocked for %1.', Comment = '%1 = posting group combination';
    SummaryRequirementLbl: Label 'Posting groups and posting matrix (SKR03/SKR04)';
    SummaryLbl: Label '%1 records are created or assigned, %2 already exist, %3 existing records differ and stay unchanged, %4 could not be set up.', Comment = '%1 = created or assigned, %2 = existing, %3 = kept, %4 = failed';
    SummaryActionLbl: Label 'Only missing records are added. Existing and manual setup is never overwritten.';
    ProblemRequirementLbl: Label 'Posting setup problems';
    ProblemActionLbl: Label 'Check the permissions and the G/L accounts named here, then run the setup again.';
    ValidationRequirementLbl: Label 'Validation of the posting setup';
    ValidationOkLbl: Label '%1 checks passed. Accounts, groups, matrices and generated master data are consistent.', Comment = '%1 = number of checks';
    ValidationIssuesLbl: Label '%1 of %2 checks found a problem: %3', Comment = '%1 = problems, %2 = checks, %3 = first problems';
    ValidationActionLbl: Label 'The check only reports. Complete the named setup manually or run the setup again.';
    UnclassifiedRequirementLbl: Label 'Accounts without a clear product group';
    UnclassifiedLbl: Label '%1 accounts could not be classified and keep their default group: %2', Comment = '%1 = number, %2 = first account numbers';
    UnclassifiedActionLbl: Label 'Assign the product posting group of these accounts manually if they are needed for direct posting.';
    IssueAccountLbl: Label 'Account %1 is missing, blocked or not a posting account.', Comment = '%1 = G/L account no.';
    IssueGroupLbl: Label 'Posting group %1 is missing.', Comment = '%1 = posting group';
    IssueVATLbl: Label 'VAT posting setup %1/%2 is missing.', Comment = '%1 = VAT business group, %2 = VAT product group';
    IssueGeneralLbl: Label 'General posting setup %1/%2 is missing.', Comment = '%1 = general business group, %2 = general product group';
    IssueProtectedLbl: Label 'System account %1 allows direct posting.', Comment = '%1 = G/L account no.';
    IssueLinkLbl: Label 'Account %1 lacks its posting type or posting groups.', Comment = '%1 = G/L account no.';
    IssueConflictLbl: Label 'Account %1 has a posting type that contradicts its role.', Comment = '%1 = G/L account no.';
    SetupInvalidErr: Label 'The finance setup is incomplete, so no dependent data is generated. %1 problems: %2', Comment = '%1 = number of problems, %2 = first problems';
    IssueInventoryLbl: Label 'Inventory posting setup for group %1 is missing.', Comment = '%1 = inventory posting group';
}
