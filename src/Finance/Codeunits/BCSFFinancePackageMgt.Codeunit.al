namespace BCScenarioFactory.Finance;

using BCScenarioFactory.Core;
using BCScenarioFactory.Lifecycle;
using BCScenarioFactory.ScenarioManagement;
using BCScenarioFactory.SetupManager;
using Microsoft.Bank.BankAccount;
using Microsoft.CRM.Setup;
using Microsoft.Finance.FinancialReports;
using Microsoft.Finance.GeneralLedger.Account;
using Microsoft.Finance.GeneralLedger.Journal;
using Microsoft.Finance.GeneralLedger.Ledger;
using Microsoft.Finance.GeneralLedger.Setup;
using Microsoft.Finance.VAT.Setup;
using Microsoft.Foundation.Enums;
using Microsoft.Foundation.NoSeries;
using Microsoft.Foundation.Address;
using Microsoft.Foundation.PaymentTerms;
using Microsoft.Inventory.Item;
using Microsoft.Inventory.Location;
using Microsoft.Inventory.Ledger;
using Microsoft.Inventory.Setup;
using Microsoft.Purchases.Setup;
using Microsoft.Purchases.Vendor;
using Microsoft.Sales.Customer;
using Microsoft.Sales.Setup;
using System.Security.AccessControl;
using System.Security.User;

codeunit 90400 "BCSF Finance Package Mgt"
{
    Access = Internal;
    Permissions = tabledata "BCSF Finance Package" = I;

    [CommitBehavior(CommitBehavior::Error)]
    internal procedure InitializeCompany(Mode: Enum "BCSF Finance Mode")
    var
        TempDiff: Record "BCSF Setup Diff" temporary;
        CurrentMode: Enum "BCSF Finance Mode";
    begin
        CurrentMode := GetAppliedMode();
        if (CurrentMode <> CurrentMode::Existing) and (CurrentMode <> Mode) then
            Error(DifferentPackageLbl);
        if Mode = Mode::Existing then begin
            Inspect(Mode, WorkDate(), true, true, TempDiff);
            ThrowIfBlocked(TempDiff);
            exit;
        end;
        Apply(Mode);
    end;

    procedure CheckPostingFoundation()
    var
        Inventory: Record "Inventory Setup";
        Ledger: Record "G/L Entry";
        ItemLedger: Record "Item Ledger Entry";
    begin
        Inventory.Get();
        if Inventory."Automatic Cost Posting" then
            exit;
        Ledger.SecurityFiltering(SecurityFilter::Disallowed);
        ItemLedger.SecurityFiltering(SecurityFilter::Disallowed);
        if not Ledger.IsEmpty() or not ItemLedger.IsEmpty() or not Inventory.WritePermission() then
            Error(AutomaticCostErr);
    end;

    [CommitBehavior(CommitBehavior::Error)]
    procedure PreparePostingFoundation()
    var
        Inventory: Record "Inventory Setup";
        Ledger: Record "G/L Entry";
        ItemLedger: Record "Item Ledger Entry";
        Guard: Codeunit "BCSF Environment Guard";
    begin
        Guard.EnsureCanConfigure(CompanyName());
        Inventory.LockTable();
        Inventory.Get();
        if Inventory."Automatic Cost Posting" then
            exit;
        // Never silently change cost policy in a company that already has posted activity.
        Ledger.SecurityFiltering(SecurityFilter::Disallowed);
        ItemLedger.SecurityFiltering(SecurityFilter::Disallowed);
        Ledger.LockTable();
        ItemLedger.LockTable();
        if not Ledger.IsEmpty() or not ItemLedger.IsEmpty() then
            Error(AutomaticCostErr);
        Inventory.Validate("Automatic Cost Posting", true);
        Inventory.Modify(true);
    end;

    /// <summary>
    /// Adds missing accounts of the packaged DATEV chart to an already initialized SKR03/SKR04 company (SF-061).
    /// Existing accounts and posting setup are not changed; without insert permission nothing happens and existing processes continue unchanged.
    /// </summary>
    internal procedure SyncChartAccounts()
    var
        TempDiff: Record "BCSF Setup Diff" temporary;
        ChartData: Codeunit "BCSF Chart Data Mgt";
        PostingSetup: Codeunit "BCSF Posting Setup Mgt";
        Guard: Codeunit "BCSF Environment Guard";
        Mode: Enum "BCSF Finance Mode";
    begin
        Mode := GetAppliedMode();
        if not IsExtended(Mode) then
            exit;
        Guard.EnsureCanConfigure(CompanyName());
        if not HasSetupWritePermission(Database::"G/L Account", true) then
            exit;
        PostingSetup.EnsureGroups(Mode, true);
        ChartData.SyncChart(Mode, GetTestPostingGroup(Mode), ExtraGroup(Mode, 'DIENST'), ExtraGroup(Mode, 'ERM'), ExtraGroup(Mode, 'NULL'), ExtraGroup(Mode, 'FREI'), ExtraGroup(Mode, 'OHNE'), true, TempDiff);
        // SCF-FIN (SF-062): product groups, VAT/general matrix and partner groups; adds only what is missing.
        PostingSetup.CompleteExisting(Mode);
    end;

    /// <summary>G/L account numbers of the package roles (bank, receivables, sales, ...). They keep the groups the package gave them.</summary>
    internal procedure GetPackageAccountNos(Mode: Enum "BCSF Finance Mode"; var AccountNos: List of [Code[20]])
    var
        TempDiff: Record "BCSF Setup Diff" temporary;
        Nos: Dictionary of [Code[20], Code[20]];
        AccountNo: Code[20];
    begin
        Clear(AccountNos);
        if not (Mode in [Mode::SKR03, Mode::SKR04]) then
            exit;
        BuildAccounts(Mode, Nos, false, false, TempDiff);
        foreach AccountNo in Nos.Values() do
            AccountNos.Add(AccountNo);
    end;

    procedure CheckInitialization(Mode: Enum "BCSF Finance Mode")
    var
        TempDiff: Record "BCSF Setup Diff" temporary;
        SetupManager: Codeunit "BCSF Setup Manager";
    begin
        if not (Mode in [Mode::Existing, Mode::SKR03, Mode::SKR04]) then
            Error(ApplyBlockedErr);
        if (GetAppliedMode() <> "BCSF Finance Mode"::Existing) and (GetAppliedMode() <> Mode) then
            Error(DifferentPackageLbl);
        Inspect(Mode, WorkDate(), false, true, TempDiff);
        if SetupManager.HasBlockers(TempDiff) then
            ThrowFirstBlocker(TempDiff);
    end;

    local procedure ThrowIfBlocked(var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Manager: Codeunit "BCSF Setup Manager";
    begin
        if Manager.HasBlockers(TempDiff) then
            ThrowFirstBlocker(TempDiff);
    end;

    local procedure ThrowFirstBlocker(var TempDiff: Record "BCSF Setup Diff" temporary)
    begin
        TempDiff.Reset();
        TempDiff.SetRange(Blocked, true);
        if TempDiff.FindFirst() then
            Error(UsePackageQst, TempDiff.Requirement, TempDiff.Finding, TempDiff.Action);
        Error(ApplyBlockedErr);
    end;

    procedure GetVersion(Mode: Enum "BCSF Finance Mode"): Code[20]
    var
        Package: Record "BCSF Finance Package";
    begin
        if Package.Get(PackageKeyTok) then
            if Package.Mode = Mode then
                exit(Package.Version);
        exit(VersionTok);
    end;

    procedure GetAppliedMode(): Enum "BCSF Finance Mode"
    var
        Package: Record "BCSF Finance Package";
    begin
        if Package.Get(PackageKeyTok) then
            exit(Package.Mode);
        exit("BCSF Finance Mode"::Existing);
    end;

    local procedure Preview(Mode: Enum "BCSF Finance Mode"; var TempDiff: Record "BCSF Setup Diff" temporary): Boolean
    var
        SetupManager: Codeunit "BCSF Setup Manager";
    begin
        if not (Mode in [Mode::Existing, Mode::SKR03, Mode::SKR04]) then
            Error(ApplyBlockedErr);
        TempDiff.Reset();
        TempDiff.DeleteAll();
        Inspect(Mode, WorkDate(), false, false, TempDiff);
        TempDiff.Reset();
        exit(not SetupManager.HasBlockers(TempDiff));
    end;

    [CommitBehavior(CommitBehavior::Error)]
    local procedure Apply(Mode: Enum "BCSF Finance Mode")
    var
        Package: Record "BCSF Finance Package";
        TempDiff: Record "BCSF Setup Diff" temporary;
        Guard: Codeunit "BCSF Environment Guard";
        SetupManager: Codeunit "BCSF Setup Manager";
    begin
        if Mode = Mode::Existing then
            exit;
        Guard.EnsureCanConfigure(CompanyName());
        Package.LockTable();
        Inspect(Mode, WorkDate(), false, true, TempDiff);
        if SetupManager.HasBlockers(TempDiff) then
            ThrowFirstBlocker(TempDiff);
        Inspect(Mode, WorkDate(), true, true, TempDiff);
        if not Package.Get(PackageKeyTok) then begin
            Package.Init();
            Package."Primary Key" := PackageKeyTok;
            Package.Mode := Mode;
            Package."Reference Year" := 2026;
            Package.Version := VersionTok;
            Package.Insert(true);
        end;
    end;

    /// <summary>The test package uses one common code for the posting groups in its supported trade example.</summary>
    procedure GetTestPostingGroup(Mode: Enum "BCSF Finance Mode"): Code[20]
    begin
        case Mode of
            Mode::SKR03:
                if GetVersion(Mode) = '1.0.0' then
                    exit('BCSF03')
                else
                    exit('INLAND03');
            Mode::SKR04:
                if GetVersion(Mode) = '1.0.0' then
                    exit('BCSF04')
                else
                    exit('INLAND04');
            else
                exit('');
        end;
    end;

    local procedure Inspect(Mode: Enum "BCSF Finance Mode"; EffectiveDate: Date; Write: Boolean; Initializing: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Package: Record "BCSF Finance Package";
        Ledger: Record "G/L Entry";
        Location: Record Location;
        Inventory: Record "Inventory Setup";
        SetupManager: Codeunit "BCSF Setup Manager";
        ExistingFoundation: Codeunit "BCSF Demo Partner Setup";
        ChartData: Codeunit "BCSF Chart Data Mgt";
        PostingSetup: Codeunit "BCSF Posting Setup Mgt";
        AccountNos: Dictionary of [Code[20], Code[20]];
        GroupCode: Code[20];
        ReportPrefix: Code[6];
        AllowCreate: Boolean;
    begin
        if not Write then
            if (Mode <> Mode::Existing) and (GetVersion(Mode) = '1.0.0') then
                CheckFoundation(EffectiveDate, TempDiff);
        if Mode = Mode::Existing then begin
            ExistingFoundation.PrepareExisting(EffectiveDate, Write, TempDiff);
            CheckExisting(TempDiff);
            exit;
        end;
        if not Write then
            SetupManager.AddFinding(TempDiff, StrSubstNo(PackageLbl, Format(Mode), 2026, GetVersion(Mode)), false, SourceLbl, TestOnlyLbl);
        Package.SecurityFiltering(SecurityFilter::Disallowed);
        Inventory.SecurityFiltering(SecurityFilter::Disallowed);
        Location.SecurityFiltering(SecurityFilter::Disallowed);
        Ledger.SecurityFiltering(SecurityFilter::Disallowed);
        if not Ledger.ReadPermission() or not Package.ReadPermission() then begin
            if Write then
                Error(ApplyBlockedErr);
            SetupManager.AddFinding(TempDiff, Format(Mode), true, PermissionLbl, ResolveLbl);
            exit;
        end;
        if Write then
            Ledger.LockTable();
        AllowCreate := Ledger.IsEmpty();
        if Package.Get(PackageKeyTok) then begin
            if (Package.Mode <> Mode) or (Package."Reference Year" <> 2026) or not (Package.Version in ['1.0.0', '2.0.0', '3.0.0', '4.0.0', VersionTok]) then begin
                if Write then
                    Error(ApplyBlockedErr);
                SetupManager.AddFinding(TempDiff, Format(Mode), true, DifferentPackageLbl, ResolveLbl);
                exit;
            end;
        end else
            if not AllowCreate then begin
                if Write then
                    Error(ApplyBlockedErr);
                SetupManager.AddFinding(TempDiff, Format(Mode), true, PostedCompanyLbl, ResolveLbl);
                exit;
            end;
        GroupCode := GetTestPostingGroup(Mode);
        case Mode of
            Mode::SKR03:
                ReportPrefix := 'SF03';
            Mode::SKR04:
                ReportPrefix := 'SF04';
            else
                Error(ApplyBlockedErr);
        end;
        if GetVersion(Mode) <> '1.0.0' then
            BuildFoundation(EffectiveDate, Write, AllowCreate, Initializing, TempDiff);
        VATBusiness(GroupCode, Write, AllowCreate, TempDiff);
        VATProduct(GroupCode, Write, AllowCreate, TempDiff);
        GenBusiness(GroupCode, Write, AllowCreate, TempDiff);
        GenProduct(GroupCode, Write, AllowCreate, TempDiff);
        InventoryGroup(GroupCode, Write, AllowCreate, TempDiff);
        // Order of the extended setup: posting groups, then G/L accounts linked to them, then the VAT and general posting matrices.
        if IsExtended(Mode) then begin
            ExtendedGroups(Mode, Write, AllowCreate, TempDiff);
            // The product groups of the central posting setup must exist before the accounts that refer to them.
            PostingSetup.EnsureGroups(Mode, Write);
        end;
        BuildAccounts(Mode, AccountNos, Write, AllowCreate, TempDiff);
        CustomerGroup(GroupCode, AccountNos.Get('AR'), Write, AllowCreate, TempDiff);
        VendorGroup(GroupCode, AccountNos.Get('AP'), Write, AllowCreate, TempDiff);
        VATMatrix(GroupCode, AccountNos.Get('INPUTVAT'), AccountNos.Get('OUTPUTVAT'), Write, AllowCreate, TempDiff);
        if IsExtended(Mode) then
            ExtendedVATMatrix(Mode, AccountNos, Write, AllowCreate, TempDiff);
        GenMatrix(GroupCode, GroupCode, AccountNos.Get('SALES'), AccountNos.Get('PURCHASES'),
          AccountNos.Get('COST'), AccountNos.Get('ACCRUAL'), Write, AllowCreate, TempDiff);
        // BC also uses the blank business group for inventory-only adjustments.
        GenMatrix('', GroupCode, AccountNos.Get('SALES'), AccountNos.Get('PURCHASES'),
          AccountNos.Get('COST'), AccountNos.Get('ACCRUAL'), Write, AllowCreate, TempDiff);
        if IsExtended(Mode) then begin
            ExtendedGeneralMatrix(Mode, AccountNos, Write, AllowCreate, TempDiff);
            // Complete DATEV chart (SF-061): after the groups and matrices it links to; independent of package size and of posted entries.
            ChartData.SyncChart(Mode, GroupCode, ExtraGroup(Mode, 'DIENST'), ExtraGroup(Mode, 'ERM'), ExtraGroup(Mode, 'NULL'), ExtraGroup(Mode, 'FREI'), ExtraGroup(Mode, 'OHNE'), Write, TempDiff);
            // SCF-FIN (SF-062): remaining posting groups, account assignment, VAT and general matrix; after the chart accounts exist.
            PostingSetup.Complete(Mode, Write, TempDiff);
        end;
        InventoryMatrix('', GroupCode, AccountNos.Get('STOCK'), AccountNos.Get('INTERIMSTOCK'), Write, AllowCreate, TempDiff);
        if Inventory.ReadPermission() then
            if Inventory.Get() and (Initializing or Inventory."Location Mandatory") and Location.ReadPermission() then begin
                Location.SetRange("Use As In-Transit", false);
                if Location.FindSet() then
                    repeat
                        InventoryMatrix(Location.Code, GroupCode, AccountNos.Get('STOCK'), AccountNos.Get('INTERIMSTOCK'), Write, AllowCreate, TempDiff);
                    until Location.Next() = 0;
            end;
        if GetVersion(Mode) <> '1.0.0' then
            BankGroup(GroupCode, AccountNos.Get('BANK'), Write, AllowCreate, TempDiff);
        BuildReports(ReportPrefix, AccountNos, Write, AllowCreate, TempDiff);
        if Write and (GetVersion(Mode) <> '1.0.0') then begin
            TempDiff.Reset();
            TempDiff.DeleteAll();
            CheckFoundation(EffectiveDate, TempDiff);
            if SetupManager.HasBlockers(TempDiff) then
                ThrowFirstBlocker(TempDiff);
        end;
    end;

    local procedure IsExtended(Mode: Enum "BCSF Finance Mode"): Boolean
    begin
        // Version 4.0.0 adds the posting group set, linked accounts and matrices below. Companies with 3.0.0 stay as they are.
        exit((Mode in [Mode::SKR03, Mode::SKR04]) and (GetVersion(Mode) in ['4.0.0', VersionTok]));
    end;

    /// <summary>
    /// Version 5.0.0 (SF-063) corrects the initial finance setup: business groups on the package accounts, purpose specific product groups
    /// for the package expense accounts, no stock or sales accounts on pure expense groups. Companies with 4.0.0 keep their expected values.
    /// </summary>
    internal procedure IsCorrected(Mode: Enum "BCSF Finance Mode"): Boolean
    begin
        exit((Mode in [Mode::SKR03, Mode::SKR04]) and (GetVersion(Mode) = VersionTok));
    end;

    /// <summary>The reduced rate (7 %) product group of the extended package, empty for packages without it.</summary>
    internal procedure GetReducedRateGroup(Mode: Enum "BCSF Finance Mode"): Code[20]
    begin
        if IsExtended(Mode) then
            exit(ExtraGroup(Mode, 'ERM'));
        exit('');
    end;

    local procedure GroupSuffix(Mode: Enum "BCSF Finance Mode"): Code[2]
    begin
        if Mode = Mode::SKR03 then
            exit('03');
        exit('04');
    end;

    /// <summary>Posting group codes of the extended set. Domestic 19% is the existing common code.</summary>
    local procedure ExtraGroup(Mode: Enum "BCSF Finance Mode"; Kind: Text): Code[20]
    begin
        exit(CopyStr(Kind + GroupSuffix(Mode), 1, 20));
    end;

    /// <summary>Links a G/L account role to its posting type and product groups. False when the role carries no link in this package version.</summary>
    local procedure AccountLink(Mode: Enum "BCSF Finance Mode"; RoleCode: Code[20]; var PostingType: Enum "General Posting Type"; var GenProduct: Code[20]; var VATProduct: Code[20]): Boolean
    begin
        if GetVersion(Mode) = '1.0.0' then
            exit(false);
        case RoleCode of
            'SALES':
                begin
                    PostingType := PostingType::Sale;
                    GenProduct := GetTestPostingGroup(Mode);
                    VATProduct := GetTestPostingGroup(Mode);
                    exit(true);
                end;
            'PURCHASES':
                begin
                    PostingType := PostingType::Purchase;
                    GenProduct := GetTestPostingGroup(Mode);
                    VATProduct := GetTestPostingGroup(Mode);
                    exit(true);
                end;
        end;
        if not IsExtended(Mode) then
            exit(false);
        case RoleCode of
            'EXPENSE', 'OFFICE':
                begin
                    PostingType := PostingType::Purchase;
                    GenProduct := ExtraGroup(Mode, 'DIENST');
                    if IsCorrected(Mode) then
                        if RoleCode = 'OFFICE' then
                            GenProduct := ExtraGroup(Mode, 'BUERO')
                        else
                            GenProduct := ExtraGroup(Mode, 'SONSTIGES');
                    VATProduct := GetTestPostingGroup(Mode);
                    exit(true);
                end;
            'RENT':
                begin
                    PostingType := PostingType::Purchase;
                    GenProduct := ExtraGroup(Mode, 'NULL');
                    VATProduct := ExtraGroup(Mode, 'NULL');
                    if IsCorrected(Mode) then begin
                        // Rent is the purpose; letting of real estate is tax exempt unless the landlord opted for tax.
                        GenProduct := ExtraGroup(Mode, 'RAUMKOSTEN');
                        VATProduct := ExtraGroup(Mode, 'FREI');
                    end;
                    exit(true);
                end;
            'PURCH7':
                begin
                    PostingType := PostingType::Purchase;
                    GenProduct := ExtraGroup(Mode, 'ERM');
                    VATProduct := ExtraGroup(Mode, 'ERM');
                    exit(true);
                end;
            'SALES7':
                begin
                    PostingType := PostingType::Sale;
                    GenProduct := ExtraGroup(Mode, 'ERM');
                    VATProduct := ExtraGroup(Mode, 'ERM');
                    exit(true);
                end;
            'SALES0':
                begin
                    PostingType := PostingType::Sale;
                    GenProduct := ExtraGroup(Mode, 'NULL');
                    VATProduct := ExtraGroup(Mode, 'NULL');
                    if IsCorrected(Mode) then
                        VATProduct := ExtraGroup(Mode, 'FREI');
                    exit(true);
                end;
        end;
        exit(false);
    end;

    /// <summary>Account numbers of the given roles that exist in this package version, joined for a totaling filter.</summary>
    local procedure Pick(Nos: Dictionary of [Code[20], Code[20]]; Roles: Text): Text
    var
        Role: Text;
        Result: Text;
    begin
        foreach Role in Roles.Split(',') do
            if Nos.ContainsKey(CopyStr(Role, 1, 20)) then begin
                if Result <> '' then
                    Result += '|';
                Result += Nos.Get(CopyStr(Role, 1, 20));
            end;
        exit(Result);
    end;

    local procedure ExtendedGroups(Mode: Enum "BCSF Finance Mode"; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Domestic: Code[20];
    begin
        Domestic := GetTestPostingGroup(Mode);
        // VAT business, VAT product, general business and general product groups. EU and third country are simplified tests with 0% VAT.
        VATBusinessNamed(ExtraGroup(Mode, 'EU'), EuGroupLbl, Write, AllowCreate, TempDiff);
        VATBusinessNamed(ExtraGroup(Mode, 'DRITT'), ThirdGroupLbl, Write, AllowCreate, TempDiff);
        VATProductNamed(ExtraGroup(Mode, 'ERM'), ReducedGroupLbl, Write, AllowCreate, TempDiff);
        VATProductNamed(ExtraGroup(Mode, 'NULL'), ZeroGroupLbl, Write, AllowCreate, TempDiff);
        GenBusinessNamed(ExtraGroup(Mode, 'EU'), EuGroupLbl, ExtraGroup(Mode, 'EU'), Write, AllowCreate, TempDiff);
        GenBusinessNamed(ExtraGroup(Mode, 'DRITT'), ThirdGroupLbl, ExtraGroup(Mode, 'DRITT'), Write, AllowCreate, TempDiff);
        GenProductNamed(ExtraGroup(Mode, 'DIENST'), ServiceGroupLbl, Domestic, Write, AllowCreate, TempDiff);
        GenProductNamed(ExtraGroup(Mode, 'ERM'), ReducedGroupLbl, ExtraGroup(Mode, 'ERM'), Write, AllowCreate, TempDiff);
        GenProductNamed(ExtraGroup(Mode, 'NULL'), ZeroGroupLbl, ExtraGroup(Mode, 'NULL'), Write, AllowCreate, TempDiff);
    end;

    local procedure VATBusinessNamed(GroupCode: Code[20]; Description: Text[100]; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Expected: Record "VAT Business Posting Group";
        MatchFields: List of [Integer];
    begin
        Expected.Init();
        Expected."Code" := GroupCode;
        Expected.Description := Description;
        if NeedsInsert(Expected, MatchFields, Write, AllowCreate, TempDiff) then
            Expected.Insert(true);
    end;

    local procedure VATProductNamed(GroupCode: Code[20]; Description: Text[100]; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Expected: Record "VAT Product Posting Group";
        MatchFields: List of [Integer];
    begin
        Expected.Init();
        Expected."Code" := GroupCode;
        Expected.Description := Description;
        if NeedsInsert(Expected, MatchFields, Write, AllowCreate, TempDiff) then
            Expected.Insert(true);
    end;

    local procedure GenBusinessNamed(GroupCode: Code[20]; Description: Text[100]; DefaultVATBusiness: Code[20]; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Expected: Record "Gen. Business Posting Group";
        MatchFields: List of [Integer];
    begin
        Expected.Init();
        Expected."Code" := GroupCode;
        Expected.Description := Description;
        Expected."Def. VAT Bus. Posting Group" := DefaultVATBusiness;
        Expected."Auto Insert Default" := true;
        MatchFields.Add(Expected.FieldNo("Def. VAT Bus. Posting Group"));
        MatchFields.Add(Expected.FieldNo("Auto Insert Default"));
        if NeedsInsert(Expected, MatchFields, Write, AllowCreate, TempDiff) then
            Expected.Insert(true);
    end;

    local procedure GenProductNamed(GroupCode: Code[20]; Description: Text[100]; DefaultVATProduct: Code[20]; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Expected: Record "Gen. Product Posting Group";
        MatchFields: List of [Integer];
    begin
        Expected.Init();
        Expected."Code" := GroupCode;
        Expected.Description := Description;
        Expected."Def. VAT Prod. Posting Group" := DefaultVATProduct;
        Expected."Auto Insert Default" := true;
        MatchFields.Add(Expected.FieldNo("Def. VAT Prod. Posting Group"));
        MatchFields.Add(Expected.FieldNo("Auto Insert Default"));
        if NeedsInsert(Expected, MatchFields, Write, AllowCreate, TempDiff) then
            Expected.Insert(true);
    end;

    local procedure ExtendedVATMatrix(Mode: Enum "BCSF Finance Mode"; Nos: Dictionary of [Code[20], Code[20]]; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Domestic: Code[20];
        Reduced: Code[20];
        Zero: Code[20];
        EU: Code[20];
        Third: Code[20];
    begin
        Domestic := GetTestPostingGroup(Mode);
        Reduced := ExtraGroup(Mode, 'ERM');
        Zero := ExtraGroup(Mode, 'NULL');
        EU := ExtraGroup(Mode, 'EU');
        Third := ExtraGroup(Mode, 'DRITT');
        // Domestic: 7% and 0% next to the existing 19% row.
        VATMatrixRow(Domestic, Reduced, 'BCSF7', 7, Nos.Get('INPUTVAT7'), Nos.Get('OUTPUTVAT7'), Write, AllowCreate, TempDiff);
        VATMatrixRow(Domestic, Zero, 'BCSF0', 0, '', '', Write, AllowCreate, TempDiff);
        // EU and third country: every product group exists with 0% so that no document stops on a missing matrix row.
        VATMatrixRow(EU, Domestic, 'BCSFEU', 0, '', '', Write, AllowCreate, TempDiff);
        VATMatrixRow(EU, Reduced, 'BCSFEU', 0, '', '', Write, AllowCreate, TempDiff);
        VATMatrixRow(EU, Zero, 'BCSFEU', 0, '', '', Write, AllowCreate, TempDiff);
        VATMatrixRow(Third, Domestic, 'BCSFNON', 0, '', '', Write, AllowCreate, TempDiff);
        VATMatrixRow(Third, Reduced, 'BCSFNON', 0, '', '', Write, AllowCreate, TempDiff);
        VATMatrixRow(Third, Zero, 'BCSFNON', 0, '', '', Write, AllowCreate, TempDiff);
    end;

    local procedure ExtendedGeneralMatrix(Mode: Enum "BCSF Finance Mode"; Nos: Dictionary of [Code[20], Code[20]]; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Domestic: Code[20];
        Business: Code[20];
        BusinessCodes: List of [Code[20]];
    begin
        Domestic := GetTestPostingGroup(Mode);
        BusinessCodes.Add(Domestic);
        BusinessCodes.Add(ExtraGroup(Mode, 'EU'));
        BusinessCodes.Add(ExtraGroup(Mode, 'DRITT'));
        BusinessCodes.Add('');
        foreach Business in BusinessCodes do begin
            // From 5.0.0 the service and zero rate groups are pure expense/revenue groups without stock accounts; the posting
            // setup completion (BCSF Posting Setup Mgt) creates their rows from the central data.
            if not IsCorrected(Mode) then
                GenMatrix(Business, ExtraGroup(Mode, 'DIENST'), Nos.Get('SALES'), Nos.Get('EXPENSE'), Nos.Get('COST'), Nos.Get('ACCRUAL'), Write, AllowCreate, TempDiff);
            GenMatrix(Business, ExtraGroup(Mode, 'ERM'), Nos.Get('SALES7'), Nos.Get('PURCH7'), Nos.Get('COST'), Nos.Get('ACCRUAL'), Write, AllowCreate, TempDiff);
            if not IsCorrected(Mode) then
                GenMatrix(Business, ExtraGroup(Mode, 'NULL'), Nos.Get('SALES0'), Nos.Get('RENT'), Nos.Get('COST'), Nos.Get('ACCRUAL'), Write, AllowCreate, TempDiff);
        end;
        // Goods (19%) for the EU and third country partners; the domestic and blank rows already exist.
        GenMatrix(ExtraGroup(Mode, 'EU'), Domestic, Nos.Get('SALES'), Nos.Get('PURCHASES'), Nos.Get('COST'), Nos.Get('ACCRUAL'), Write, AllowCreate, TempDiff);
        GenMatrix(ExtraGroup(Mode, 'DRITT'), Domestic, Nos.Get('SALES'), Nos.Get('PURCHASES'), Nos.Get('COST'), Nos.Get('ACCRUAL'), Write, AllowCreate, TempDiff);
    end;

    local procedure BuildAccounts(Mode: Enum "BCSF Finance Mode"; var Nos: Dictionary of [Code[20], Code[20]]; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    begin
        AddAccount(Mode, Nos, 'BANK', '1200', '1800', BankLbl, "G/L Account Category"::Assets,
          true, Write, AllowCreate, TempDiff);
        AddAccount(Mode, Nos, 'AR', '1400', '1200', ReceivableLbl, "G/L Account Category"::Assets,
          false, Write, AllowCreate, TempDiff);
        AddAccount(Mode, Nos, 'AP', '1600', '3300', PayableLbl, "G/L Account Category"::Liabilities,
          false, Write, AllowCreate, TempDiff);
        AddAccount(Mode, Nos, 'STOCK', '3980', '1140', StockLbl, "G/L Account Category"::Assets,
          false, Write, AllowCreate, TempDiff);
        AddAccount(Mode, Nos, 'INPUTVAT', '1576', '1406', InputVATLbl, "G/L Account Category"::Assets,
          false, Write, AllowCreate, TempDiff);
        AddAccount(Mode, Nos, 'OUTPUTVAT', '1776', '3806', OutputVATLbl, "G/L Account Category"::Liabilities,
          false, Write, AllowCreate, TempDiff);
        AddAccount(Mode, Nos, 'EQUITY', '0800', '2900', EquityLbl, "G/L Account Category"::Equity,
          true, Write, AllowCreate, TempDiff);
        AddAccount(Mode, Nos, 'SALES', '8400', '4400', SalesLbl, "G/L Account Category"::Income,
          GetVersion(Mode) <> '1.0.0', Write, AllowCreate, TempDiff);
        AddAccount(Mode, Nos, 'PURCHASES', '3400', '5400', PurchasesLbl, "G/L Account Category"::"Cost of Goods Sold",
          GetVersion(Mode) <> '1.0.0', Write, AllowCreate, TempDiff);
        AddAccount(Mode, Nos, 'COST', '3960', '5880', CostLbl, "G/L Account Category"::"Cost of Goods Sold",
          false, Write, AllowCreate, TempDiff);
        AddAccount(Mode, Nos, 'EXPENSE', '4900', '6300', ExpenseLbl, "G/L Account Category"::Expense,
          true, Write, AllowCreate, TempDiff);
        AddAccount(Mode, Nos, 'OFFICE', '4930', '6815', OfficeLbl, "G/L Account Category"::Expense,
          true, Write, AllowCreate, TempDiff);
        if GetVersion(Mode) = '1.0.0' then begin
            AddAccount(Mode, Nos, 'INTERIMSTOCK', 'BCSF-INT', 'BCSF-INT', InterimStockLbl, "G/L Account Category"::Assets,
          false, Write, AllowCreate, TempDiff);
            AddAccount(Mode, Nos, 'ACCRUAL', 'BCSF-ACCR', 'BCSF-ACCR', AccrualLbl, "G/L Account Category"::Liabilities,
          false, Write, AllowCreate, TempDiff);
        end else begin
            AddAccount(Mode, Nos, 'INTERIMSTOCK', '3970', '1190', InterimStockLbl, "G/L Account Category"::Assets,
                false, Write, AllowCreate, TempDiff);
            AddAccount(Mode, Nos, 'ACCRUAL', '1790', '3390', AccrualLbl, "G/L Account Category"::Liabilities,
                false, Write, AllowCreate, TempDiff);
            AddAccount(Mode, Nos, 'CASH', '1000', '1600', CashLbl, "G/L Account Category"::Assets,
                true, Write, AllowCreate, TempDiff);
            if IsExtended(Mode) then begin
                // Accounts of the other tax rates and typical expense types, linked to the posting groups created before.
                AddAccount(Mode, Nos, 'INPUTVAT7', '1571', '1401', InputVAT7Lbl, "G/L Account Category"::Assets,
                    false, Write, AllowCreate, TempDiff);
                AddAccount(Mode, Nos, 'OUTPUTVAT7', '1771', '3801', OutputVAT7Lbl, "G/L Account Category"::Liabilities,
                    false, Write, AllowCreate, TempDiff);
                AddAccount(Mode, Nos, 'SALES7', '8300', '4300', Sales7Lbl, "G/L Account Category"::Income,
                    true, Write, AllowCreate, TempDiff);
                AddAccount(Mode, Nos, 'SALES0', '8120', '4120', Sales0Lbl, "G/L Account Category"::Income,
                    true, Write, AllowCreate, TempDiff);
                AddAccount(Mode, Nos, 'PURCH7', '3300', '5300', Purchases7Lbl, "G/L Account Category"::"Cost of Goods Sold",
                    true, Write, AllowCreate, TempDiff);
                AddAccount(Mode, Nos, 'RENT', '4210', '6310', RentLbl, "G/L Account Category"::Expense,
                    true, Write, AllowCreate, TempDiff);
            end;
            TotalAccount('1998', AssetsLbl, Pick(Nos, 'BANK,CASH,AR,STOCK,INTERIMSTOCK,INPUTVAT,INPUTVAT7'),
                "G/L Account Category"::Assets, Write, AllowCreate, TempDiff);
            TotalAccount('3998', LiabEquityLbl, Pick(Nos, 'AP,OUTPUTVAT,OUTPUTVAT7,ACCRUAL,EQUITY'),
                "G/L Account Category"::Liabilities, Write, AllowCreate, TempDiff);
            TotalAccount('9998', ProfitLbl, Pick(Nos, 'SALES,SALES7,SALES0,PURCHASES,PURCH7,COST,EXPENSE,OFFICE,RENT'),
                "G/L Account Category"::Income, Write, AllowCreate, TempDiff);
        end;
    end;

    local procedure AddAccount(Mode: Enum "BCSF Finance Mode"; var Nos: Dictionary of [Code[20], Code[20]]; RoleCode: Code[20]; SKR03No: Code[20]; SKR04No: Code[20]; AccountName: Text[100]; Category: Enum "G/L Account Category"; Direct: Boolean; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Expected: Record "G/L Account";
        MatchFields: List of [Integer];
        PostingType: Enum "General Posting Type";
        LinkGenProduct: Code[20];
        LinkVATProduct: Code[20];
        HasLink: Boolean;
    begin
        Expected.Init();
        HasLink := AccountLink(Mode, RoleCode, PostingType, LinkGenProduct, LinkVATProduct);
        if Mode = Mode::SKR03 then
            Expected."No." := SKR03No
        else
            Expected."No." := SKR04No;
        Nos.Add(RoleCode, Expected."No.");
        Expected.Name := AccountName;
        Expected."Account Type" := Expected."Account Type"::Posting;
        Expected."Account Category" := Category;
        Expected."Direct Posting" := Direct;
        if Category in [Category::Income, Category::"Cost of Goods Sold", Category::Expense] then
            Expected."Income/Balance" := Expected."Income/Balance"::"Income Statement"
        else
            Expected."Income/Balance" := Expected."Income/Balance"::"Balance Sheet";
        if HasLink then begin
            Expected."Gen. Prod. Posting Group" := LinkGenProduct;
            Expected."VAT Prod. Posting Group" := LinkVATProduct;
            Expected."Gen. Posting Type" := PostingType;
        end;
        MatchFields.Add(Expected.FieldNo("Account Type"));
        MatchFields.Add(Expected.FieldNo("Account Category"));
        MatchFields.Add(Expected.FieldNo("Income/Balance"));
        MatchFields.Add(Expected.FieldNo("Direct Posting"));
        MatchFields.Add(Expected.FieldNo(Blocked));
        MatchFields.Add(Expected.FieldNo("Gen. Posting Type"));
        // The posting groups are compared only for the older packages. From 4.0.0 on, the group assignment is part of the creation
        // (5.0.0 also sets the business groups); a companion checks the result and companies with 4.0.0 stay compatible.
        if not IsExtended(Mode) then begin
            MatchFields.Add(Expected.FieldNo("Gen. Bus. Posting Group"));
            MatchFields.Add(Expected.FieldNo("Gen. Prod. Posting Group"));
            MatchFields.Add(Expected.FieldNo("VAT Bus. Posting Group"));
            MatchFields.Add(Expected.FieldNo("VAT Prod. Posting Group"));
        end;
        MatchFields.Add(Expected.FieldNo("Debit/Credit"));
        if NeedsInsert(Expected, MatchFields, Write, AllowCreate, TempDiff)
        then begin
            Expected.Validate(Name, AccountName);
            if HasLink then begin
                if IsCorrected(Mode) then
                    Expected.Validate("Gen. Bus. Posting Group", GetTestPostingGroup(Mode));
                Expected.Validate("Gen. Prod. Posting Group", LinkGenProduct);
                Expected.Validate("VAT Prod. Posting Group", LinkVATProduct);
            end;
            Expected.Insert(true);
        end;
    end;

    local procedure TotalAccount(No: Code[20]; Name: Text[100]; Totaling: Text[250]; Category: Enum "G/L Account Category"; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Expected: Record "G/L Account";
        MatchFields: List of [Integer];
    begin
        Expected.Init();
        Expected."No." := No;
        Expected.Name := Name;
        Expected."Account Type" := Expected."Account Type"::Total;
        Expected.Totaling := Totaling;
        Expected."Direct Posting" := false;
        Expected."Account Category" := Category;
        if Category = Category::Income then
            Expected."Income/Balance" := Expected."Income/Balance"::"Income Statement"
        else
            Expected."Income/Balance" := Expected."Income/Balance"::"Balance Sheet";
        MatchFields.Add(Expected.FieldNo("Account Type"));
        MatchFields.Add(Expected.FieldNo(Totaling));
        MatchFields.Add(Expected.FieldNo("Direct Posting"));
        MatchFields.Add(Expected.FieldNo("Income/Balance"));
        MatchFields.Add(Expected.FieldNo("Account Category"));
        if NeedsInsert(Expected, MatchFields, Write, AllowCreate, TempDiff) then begin
            Expected.Validate(Totaling, Totaling);
            Expected.Insert(true);
        end;
    end;

    local procedure BankGroup(Code: Code[20]; AccountNo: Code[20]; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Expected: Record "Bank Account Posting Group";
        MatchFields: List of [Integer];
    begin
        Expected.Init();
        Expected.Code := Code;
        Expected."G/L Account No." := AccountNo;
        MatchFields.Add(Expected.FieldNo("G/L Account No."));
        if NeedsInsert(Expected, MatchFields, Write, AllowCreate, TempDiff) then
            Expected.Insert(true);
    end;

    local procedure BuildFoundation(EffectiveDate: Date; Write: Boolean; AllowCreate: Boolean; Initializing: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Foundation: Codeunit "BCSF Demo Partner Setup";
    begin
        Foundation.Prepare(EffectiveDate, Write, AllowCreate, Initializing, TempDiff);
    end;

    local procedure VATBusiness(GroupCode: Code[20]; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Expected: Record "VAT Business Posting Group";
        MatchFields: List of [Integer];
    begin
        Expected.Init();
        Expected."Code" := GroupCode;
        Expected.Description := TestGroupLbl;
        if NeedsInsert(Expected, MatchFields, Write, AllowCreate, TempDiff) then
            Expected.Insert(true);
    end;

    local procedure VATProduct(GroupCode: Code[20]; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Expected: Record "VAT Product Posting Group";
        MatchFields: List of [Integer];
    begin
        Expected.Init();
        Expected."Code" := GroupCode;
        Expected.Description := TestGroupLbl;
        if NeedsInsert(Expected, MatchFields, Write, AllowCreate, TempDiff) then
            Expected.Insert(true);
    end;

    local procedure GenBusiness(GroupCode: Code[20]; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Expected: Record "Gen. Business Posting Group";
        MatchFields: List of [Integer];
    begin
        Expected.Init();
        Expected."Code" := GroupCode;
        Expected.Description := TestGroupLbl;
        Expected."Def. VAT Bus. Posting Group" := GroupCode;
        Expected."Auto Insert Default" := true;
        MatchFields.Add(Expected.FieldNo("Def. VAT Bus. Posting Group"));
        MatchFields.Add(Expected.FieldNo("Auto Insert Default"));
        if NeedsInsert(Expected, MatchFields, Write, AllowCreate, TempDiff) then
            Expected.Insert(true);
    end;

    local procedure GenProduct(GroupCode: Code[20]; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Expected: Record "Gen. Product Posting Group";
        MatchFields: List of [Integer];
    begin
        Expected.Init();
        Expected."Code" := GroupCode;
        Expected.Description := TestGroupLbl;
        Expected."Def. VAT Prod. Posting Group" := GroupCode;
        Expected."Auto Insert Default" := true;
        MatchFields.Add(Expected.FieldNo("Def. VAT Prod. Posting Group"));
        MatchFields.Add(Expected.FieldNo("Auto Insert Default"));
        if NeedsInsert(Expected, MatchFields, Write, AllowCreate, TempDiff) then
            Expected.Insert(true);
    end;

    local procedure InventoryGroup(GroupCode: Code[20]; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Expected: Record "Inventory Posting Group";
        MatchFields: List of [Integer];
    begin
        Expected.Init();
        Expected."Code" := GroupCode;
        Expected.Description := TestGroupLbl;
        if NeedsInsert(Expected, MatchFields, Write, AllowCreate, TempDiff) then
            Expected.Insert(true);
    end;

    local procedure CustomerGroup(GroupCode: Code[20]; AccountNo: Code[20]; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Expected: Record "Customer Posting Group";
        MatchFields: List of [Integer];
    begin
        Expected.Init();
        Expected."Code" := GroupCode;
        Expected.Description := TestGroupLbl;
        Expected."Receivables Account" := AccountNo;
        Expected."View All Accounts on Lookup" := true;
        MatchFields.Add(Expected.FieldNo("Receivables Account"));
        if NeedsInsert(Expected, MatchFields, Write, AllowCreate, TempDiff) then begin
            Expected.Validate("Receivables Account", Expected."Receivables Account");
            Expected.Insert(true);
        end;
    end;

    local procedure VendorGroup(GroupCode: Code[20]; AccountNo: Code[20]; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Expected: Record "Vendor Posting Group";
        MatchFields: List of [Integer];
    begin
        Expected.Init();
        Expected."Code" := GroupCode;
        Expected.Description := TestGroupLbl;
        Expected."Payables Account" := AccountNo;
        Expected."View All Accounts on Lookup" := true;
        MatchFields.Add(Expected.FieldNo("Payables Account"));
        if NeedsInsert(Expected, MatchFields, Write, AllowCreate, TempDiff) then begin
            Expected.Validate("Payables Account", Expected."Payables Account");
            Expected.Insert(true);
        end;
    end;

    local procedure VATMatrix(GroupCode: Code[20]; PurchaseVATNo: Code[20]; SalesVATNo: Code[20]; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    begin
        VATMatrixRow(GroupCode, GroupCode, 'BCSF19', 19, PurchaseVATNo, SalesVATNo, Write, AllowCreate, TempDiff);
    end;

    local procedure VATMatrixRow(BusinessCode: Code[20]; ProductCode: Code[20]; Identifier: Code[20]; Percent: Decimal; PurchaseVATNo: Code[20]; SalesVATNo: Code[20]; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Expected: Record "VAT Posting Setup";
        MatchFields: List of [Integer];
    begin
        Expected.Init();
        Expected."VAT Bus. Posting Group" := BusinessCode;
        Expected."VAT Prod. Posting Group" := ProductCode;
        Expected."VAT Identifier" := Identifier;
        Expected."VAT %" := Percent;
        Expected."VAT Calculation Type" := Expected."VAT Calculation Type"::"Normal VAT";
        Expected."Sales VAT Account" := SalesVATNo;
        Expected."Purchase VAT Account" := PurchaseVATNo;
        Expected.Blocked := false;
        MatchFields.Add(Expected.FieldNo("VAT Identifier"));
        MatchFields.Add(Expected.FieldNo("VAT %"));
        MatchFields.Add(Expected.FieldNo("VAT Calculation Type"));
        MatchFields.Add(Expected.FieldNo("Sales VAT Account"));
        MatchFields.Add(Expected.FieldNo("Purchase VAT Account"));
        MatchFields.Add(Expected.FieldNo(Blocked));
        MatchFields.Add(Expected.FieldNo("EU Service"));
        MatchFields.Add(Expected.FieldNo("Unrealized VAT Type"));
        MatchFields.Add(Expected.FieldNo("Adjust for Payment Discount"));
        MatchFields.Add(Expected.FieldNo("Allow Non-Deductible VAT"));
        MatchFields.Add(Expected.FieldNo("Non-Deductible VAT %"));
        if NeedsInsert(Expected, MatchFields, Write, AllowCreate, TempDiff) then begin
            Expected.Validate("VAT %", Expected."VAT %");
            Expected.Validate("Sales VAT Account", Expected."Sales VAT Account");
            Expected.Validate("Purchase VAT Account", Expected."Purchase VAT Account");
            Expected.Insert(true);
        end;
    end;

    local procedure GenMatrix(BusinessCode: Code[20]; ProductCode: Code[20]; SalesNo: Code[20]; PurchasesNo: Code[20]; CostNo: Code[20]; AccrualNo: Code[20]; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Expected: Record "General Posting Setup";
        MatchFields: List of [Integer];
    begin
        Expected.Init();
        Expected."Gen. Bus. Posting Group" := BusinessCode;
        Expected."Gen. Prod. Posting Group" := ProductCode;
        Expected."Sales Account" := SalesNo;
        Expected."Purch. Account" := PurchasesNo;
        Expected."COGS Account" := CostNo;
        Expected."Inventory Adjmt. Account" := CostNo;
        Expected."Sales Credit Memo Account" := SalesNo;
        Expected."Purch. Credit Memo Account" := PurchasesNo;
        Expected."Direct Cost Applied Account" := PurchasesNo;
        Expected."COGS Account (Interim)" := CostNo;
        Expected."Invt. Accrual Acc. (Interim)" := AccrualNo;
        Expected."Sales Line Disc. Account" := SalesNo;
        Expected."Sales Inv. Disc. Account" := SalesNo;
        Expected."Purch. Line Disc. Account" := PurchasesNo;
        Expected."Purch. Inv. Disc. Account" := PurchasesNo;
        Expected.Blocked := false;
        MatchFields.Add(Expected.FieldNo("Sales Account"));
        MatchFields.Add(Expected.FieldNo("Purch. Account"));
        MatchFields.Add(Expected.FieldNo("COGS Account"));
        MatchFields.Add(Expected.FieldNo("Inventory Adjmt. Account"));
        MatchFields.Add(Expected.FieldNo("Sales Credit Memo Account"));
        MatchFields.Add(Expected.FieldNo("Purch. Credit Memo Account"));
        MatchFields.Add(Expected.FieldNo("Direct Cost Applied Account"));
        MatchFields.Add(Expected.FieldNo("COGS Account (Interim)"));
        MatchFields.Add(Expected.FieldNo("Invt. Accrual Acc. (Interim)"));
        MatchFields.Add(Expected.FieldNo("Sales Line Disc. Account"));
        MatchFields.Add(Expected.FieldNo("Sales Inv. Disc. Account"));
        MatchFields.Add(Expected.FieldNo("Purch. Line Disc. Account"));
        MatchFields.Add(Expected.FieldNo("Purch. Inv. Disc. Account"));
        MatchFields.Add(Expected.FieldNo(Blocked));
        if NeedsInsert(Expected, MatchFields, Write, AllowCreate, TempDiff) then begin
            Expected.Validate("Sales Account", Expected."Sales Account");
            Expected.Validate("Purch. Account", Expected."Purch. Account");
            Expected.Validate("COGS Account", Expected."COGS Account");
            Expected.Validate("Inventory Adjmt. Account", Expected."Inventory Adjmt. Account");
            Expected.Validate("Direct Cost Applied Account", Expected."Direct Cost Applied Account");
            Expected.Insert(true);
        end;
    end;

    local procedure InventoryMatrix(LocationCode: Code[10]; GroupCode: Code[20]; StockNo: Code[20]; InterimNo: Code[20]; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Expected: Record "Inventory Posting Setup";
        MatchFields: List of [Integer];
    begin
        Expected.Init();
        Expected."Location Code" := LocationCode;
        Expected."Invt. Posting Group Code" := GroupCode;
        Expected."Inventory Account" := StockNo;
        Expected."Inventory Account (Interim)" := InterimNo;
        Expected."View All Accounts on Lookup" := true;
        MatchFields.Add(Expected.FieldNo("Inventory Account"));
        MatchFields.Add(Expected.FieldNo("Inventory Account (Interim)"));
        if NeedsInsert(Expected, MatchFields, Write, AllowCreate, TempDiff) then begin
            Expected.Validate("Inventory Account", Expected."Inventory Account");
            Expected.Validate("Inventory Account (Interim)", Expected."Inventory Account (Interim)");
            Expected.Insert(true);
        end;
    end;

    local procedure RowHeader(ReportCode: Code[10]; Title: Text[80]; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Expected: Record "Acc. Schedule Name";
        MatchFields: List of [Integer];
    begin
        Expected.Init();
        Expected.Name := ReportCode;
        Expected.Description := Title;
        MatchFields.Add(Expected.FieldNo("Analysis View Name"));
        MatchFields.Add(Expected.FieldNo(Status));

        if NeedsInsert(Expected, MatchFields, Write, AllowCreate, TempDiff) then
            Expected.Insert(true);
    end;

    local procedure ColumnHeader(ColumnCode: Code[10]; Title: Text[80]; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Expected: Record "Column Layout Name";
        MatchFields: List of [Integer];
    begin
        Expected.Init();
        Expected.Name := ColumnCode;
        Expected.Description := Title;
        MatchFields.Add(Expected.FieldNo("Analysis View Name"));
        MatchFields.Add(Expected.FieldNo(Status));
        if NeedsInsert(Expected, MatchFields, Write, AllowCreate, TempDiff) then
            Expected.Insert(true);
    end;

    local procedure ColumnLine(ColumnCode: Code[10]; BalanceSheet: Boolean; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Expected: Record "Column Layout";
        MatchFields: List of [Integer];
    begin
        Expected.Init();
        Expected."Column Layout Name" := ColumnCode;
        Expected."Line No." := 10000;
        Expected."Column No." := 'AMOUNT';
        Expected."Column Header" := AmountLbl;
        Expected."Column Type" := Expected."Column Type"::"Net Change";
        Expected.Show := Expected.Show::Always;
        if BalanceSheet then
            Expected."Column Type" := Expected."Column Type"::"Balance at Date";
        MatchFields.Add(Expected.FieldNo("Column No."));
        MatchFields.Add(Expected.FieldNo("Column Type"));
        MatchFields.Add(Expected.FieldNo(Show));
        MatchFields.Add(Expected.FieldNo("Ledger Entry Type"));
        MatchFields.Add(Expected.FieldNo("Amount Type"));
        MatchFields.Add(Expected.FieldNo(Formula));
        MatchFields.Add(Expected.FieldNo("Comparison Date Formula"));
        MatchFields.Add(Expected.FieldNo("Comparison Period Formula"));
        MatchFields.Add(Expected.FieldNo("G/L Account Totaling"));
        MatchFields.Add(Expected.FieldNo("Budget Name"));
        MatchFields.Add(Expected.FieldNo("Show Opposite Sign"));
        if NeedsInsert(Expected, MatchFields, Write, AllowCreate, TempDiff) then
            Expected.Insert(true);
    end;

    local procedure Report(ReportCode: Code[10]; ColumnCode: Code[10]; Title: Text[80]; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Expected: Record "Financial Report";
        MatchFields: List of [Integer];
    begin
        Expected.Init();
        Expected.Name := ReportCode;
        Expected.Description := Title;
        Expected."Financial Report Row Group" := ReportCode;
        Expected."Financial Report Column Group" := ColumnCode;
        MatchFields.Add(Expected.FieldNo("Financial Report Row Group"));
        MatchFields.Add(Expected.FieldNo("Financial Report Column Group"));
        MatchFields.Add(Expected.FieldNo(UseAmountsInAddCurrency));
        MatchFields.Add(Expected.FieldNo(Dim1Filter));
        MatchFields.Add(Expected.FieldNo(Dim2Filter));
        MatchFields.Add(Expected.FieldNo(Dim3Filter));
        MatchFields.Add(Expected.FieldNo(Dim4Filter));
        MatchFields.Add(Expected.FieldNo(DateFilter));
        MatchFields.Add(Expected.FieldNo(GLBudgetFilter));
        MatchFields.Add(Expected.FieldNo(Status));
        if NeedsInsert(Expected, MatchFields, Write, AllowCreate, TempDiff) then
            Expected.Insert(true);
    end;

    local procedure ReportLine(ReportCode: Code[10]; LineNo: Integer; RowNo: Code[10]; Title: Text[100]; Totaling: Text[250]; FormulaLine: Boolean; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Expected: Record "Acc. Schedule Line";
        MatchFields: List of [Integer];
    begin
        Expected.Init();
        Expected."Schedule Name" := ReportCode;
        Expected."Line No." := LineNo;
        Expected."Row No." := RowNo;
        Expected.Description := Title;
        Expected.Totaling := Totaling;
        Expected."Totaling Type" := Expected."Totaling Type"::"Posting Accounts";
        Expected.Show := Expected.Show::Yes;
        if FormulaLine then
            Expected."Totaling Type" := Expected."Totaling Type"::Formula;
        MatchFields.Add(Expected.FieldNo("Row No."));
        MatchFields.Add(Expected.FieldNo(Totaling));
        MatchFields.Add(Expected.FieldNo("Totaling Type"));
        MatchFields.Add(Expected.FieldNo(Show));
        MatchFields.Add(Expected.FieldNo("Show Opposite Sign"));
        MatchFields.Add(Expected.FieldNo("Row Type"));
        MatchFields.Add(Expected.FieldNo("Amount Type"));
        MatchFields.Add(Expected.FieldNo("Dimension 1 Totaling"));
        MatchFields.Add(Expected.FieldNo("Dimension 2 Totaling"));
        MatchFields.Add(Expected.FieldNo("Dimension 3 Totaling"));
        MatchFields.Add(Expected.FieldNo("Dimension 4 Totaling"));
        if NeedsInsert(Expected, MatchFields, Write, AllowCreate, TempDiff) then
            Expected.Insert(true);
    end;


    local procedure BuildReports(Prefix: Code[6]; Nos: Dictionary of [Code[20], Code[20]]; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        BS: Code[10];
        PL: Code[10];
        BSCol: Code[10];
        PLCol: Code[10];
    begin
        BS := Prefix + '-BS';
        PL := Prefix + '-PL';
        BSCol := Prefix + '-BAL';
        PLCol := Prefix + '-NET';
        CheckReportKeys(BS, BSCol, 100000, Write, TempDiff);
        CheckReportKeys(PL, PLCol, 40000, Write, TempDiff);
        ColumnHeader(BSCol, BalanceLbl, Write, AllowCreate, TempDiff);
        ColumnHeader(PLCol, IncomeLbl, Write, AllowCreate, TempDiff);
        ColumnLine(BSCol, true, Write, AllowCreate, TempDiff);
        ColumnLine(PLCol, false, Write, AllowCreate, TempDiff);
        RowHeader(BS, BalanceLbl, Write, AllowCreate, TempDiff);
        RowHeader(PL, IncomeLbl, Write, AllowCreate, TempDiff);
        if Nos.ContainsKey('CASH') then
            ReportLine(BS, 10000, 'BANK', BankLbl, Nos.Get('BANK') + '|' + Nos.Get('CASH'), false, Write, AllowCreate, TempDiff)
        else
            ReportLine(BS, 10000, 'BANK', BankLbl, Nos.Get('BANK'), false, Write, AllowCreate, TempDiff);
        ReportLine(BS, 20000, 'AR', ReceivableLbl, Nos.Get('AR'), false, Write, AllowCreate, TempDiff);
        ReportLine(BS, 30000, 'STOCK', StockLbl, Nos.Get('STOCK') + '|' + Nos.Get('INTERIMSTOCK'), false, Write, AllowCreate, TempDiff);
        ReportLine(BS, 40000, 'INVAT', InputVATLbl, Pick(Nos, 'INPUTVAT,INPUTVAT7'), false, Write, AllowCreate, TempDiff);
        ReportLine(BS, 50000, 'ASSETS', AssetsLbl, 'BANK+AR+STOCK+INVAT', true, Write, AllowCreate, TempDiff);
        ReportLine(BS, 60000, 'AP', PayableLbl, Nos.Get('AP') + '|' + Nos.Get('ACCRUAL'), false, Write, AllowCreate, TempDiff);
        ReportLine(BS, 70000, 'OUTVAT', OutputVATLbl, Pick(Nos, 'OUTPUTVAT,OUTPUTVAT7'), false, Write, AllowCreate, TempDiff);
        ReportLine(BS, 80000, 'EQUITY', EquityLbl, Nos.Get('EQUITY'), false, Write, AllowCreate, TempDiff);
        ReportLine(BS, 90000, 'RESULT', ProfitLbl, Pick(Nos, 'SALES,SALES7,SALES0,PURCHASES,PURCH7,COST,EXPENSE,OFFICE,RENT'), false, Write, AllowCreate, TempDiff);
        ReportLine(BS, 100000, 'TOTAL', LiabEquityLbl, 'AP+OUTVAT+EQUITY+RESULT', true, Write, AllowCreate, TempDiff);
        ReportLine(PL, 10000, 'SALES', SalesLbl, Pick(Nos, 'SALES,SALES7,SALES0'), false, Write, AllowCreate, TempDiff);
        ReportLine(PL, 20000, 'COGS', CostLbl, Pick(Nos, 'PURCHASES,PURCH7,COST'), false, Write, AllowCreate, TempDiff);
        ReportLine(PL, 30000, 'OPEX', ExpenseLbl, Pick(Nos, 'EXPENSE,OFFICE,RENT'), false, Write, AllowCreate, TempDiff);
        ReportLine(PL, 40000, 'RESULT', ProfitLbl, 'SALES+COGS+OPEX', true, Write, AllowCreate, TempDiff);
        if GetVersion(GetAppliedModeForPrefix(Prefix)) in ['3.0.0', '4.0.0', VersionTok] then
            BuildOperatingReport(Prefix, PLCol, Nos, Write, AllowCreate, TempDiff);
        Report(BS, BSCol, BalanceLbl, Write, AllowCreate, TempDiff);
        Report(PL, PLCol, IncomeLbl, Write, AllowCreate, TempDiff);
    end;

    local procedure GetAppliedModeForPrefix(Prefix: Code[6]): Enum "BCSF Finance Mode"
    begin
        if Prefix = 'SF03' then
            exit("BCSF Finance Mode"::SKR03);
        exit("BCSF Finance Mode"::SKR04);
    end;

    local procedure BuildOperatingReport(Prefix: Code[6]; ColumnCode: Code[10]; Nos: Dictionary of [Code[20], Code[20]]; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Code: Code[10];
    begin
        Code := Prefix + '-BWA';
        CheckReportKeys(Code, ColumnCode, 60000, Write, TempDiff);
        RowHeader(Code, OperatingLbl, Write, AllowCreate, TempDiff);
        ReportLine(Code, 10000, 'SALES', SalesLbl, Pick(Nos, 'SALES,SALES7,SALES0'), false, Write, AllowCreate, TempDiff);
        ReportLine(Code, 20000, 'COGS', CostLbl, Pick(Nos, 'PURCHASES,PURCH7,COST'), false, Write, AllowCreate, TempDiff);
        ReportLine(Code, 30000, 'GROSS', GrossLbl, 'SALES+COGS', true, Write, AllowCreate, TempDiff);
        ReportLine(Code, 40000, 'OPEX', ExpenseLbl, Pick(Nos, 'EXPENSE,OFFICE,RENT'), false, Write, AllowCreate, TempDiff);
        ReportLine(Code, 50000, 'RESULT', ProfitLbl, 'GROSS+OPEX', true, Write, AllowCreate, TempDiff);
        ReportLine(Code, 60000, 'CHECK', ReconcileLbl, 'RESULT-(SALES+COGS+OPEX)', true, Write, AllowCreate, TempDiff);
        Report(Code, ColumnCode, OperatingLbl, Write, AllowCreate, TempDiff);
    end;

    local procedure CheckReportKeys(ReportCode: Code[10]; ColumnCode: Code[10]; LastRow: Integer; Write: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Row: Record "Acc. Schedule Line";
        Column: Record "Column Layout";
        SetupManager: Codeunit "BCSF Setup Manager";
        Extra: Boolean;
    begin
        Row.SecurityFiltering(SecurityFilter::Disallowed);
        Column.SecurityFiltering(SecurityFilter::Disallowed);
        Row.SetRange("Schedule Name", ReportCode);
        Column.SetRange("Column Layout Name", ColumnCode);
        Column.SetFilter("Line No.", '<>%1', 10000);
        if Write then begin
            Row.LockTable();
            Column.LockTable();
        end;
        if Row.ReadPermission() then
            if Row.FindSet() then
                repeat
                    Extra := Extra or (Row."Line No." < 10000) or (Row."Line No." > LastRow) or ((Row."Line No." mod 10000) <> 0);
                until Row.Next() = 0;
        if Column.ReadPermission() then
            Extra := Extra or not Column.IsEmpty();
        if Extra then begin
            if Write then
                Error(ApplyBlockedErr);
            SetupManager.AddFinding(TempDiff, ReportCode, true, ExtraLinesLbl, ResolveLbl);
        end;
    end;

    /// <summary>Require the actual setup operation, not unrelated delete rights. No permissions are granted.</summary>
    internal procedure HasSetupWritePermission(TableId: Integer; InsertNew: Boolean): Boolean
    var
        TempPermission: Record "Expanded Permission" temporary;
        LicensePermission: Record "License Permission";
        UserPermissions: Codeunit "User Permissions";
        Target: RecordRef;
    begin
        Target.Open(TableId);
        Target.SecurityFiltering(SecurityFilter::Disallowed);
        if not Target.ReadPermission() then
            exit(false);
        // Preserve the platform's effective license/user check when full write rights are available.
        if Target.WritePermission() then
            exit(true);
        // WritePermission includes Insert, Modify AND Delete. Package inserts do not require Delete.
        TempPermission := UserPermissions.GetEffectivePermission(TempPermission."Object Type"::"Table Data", TableId);
        LicensePermission.SecurityFiltering(SecurityFilter::Disallowed);
        if not LicensePermission.ReadPermission() then
            exit(false);
        if not LicensePermission.Get(LicensePermission."Object Type"::TableData, TableId) then
            exit(false);
        if InsertNew then
            exit((TempPermission."Insert Permission" = TempPermission."Insert Permission"::Yes) and
                (LicensePermission."Insert Permission" = LicensePermission."Insert Permission"::Yes));
        exit((TempPermission."Modify Permission" = TempPermission."Modify Permission"::Yes) and
            (LicensePermission."Modify Permission" = LicensePermission."Modify Permission"::Yes));
    end;

    internal procedure NeedsInsert(ExpectedRow: Variant; MatchFields: List of [Integer]; Write: Boolean; AllowCreate: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary): Boolean
    var
        SetupManager: Codeunit "BCSF Setup Manager";
        Expected: RecordRef;
        Actual: RecordRef;
        ExpectedField: FieldRef;
        ActualField: FieldRef;
        FieldNo: Integer;
        Requirement: Text;
        KeyHint: Text;
        Difference: Text;
        Found: Boolean;
    begin
        Expected.GetTable(ExpectedRow);
        Actual.Open(Expected.Number());
        Actual.SecurityFiltering(SecurityFilter::Disallowed);
        KeyHint := Format(Expected.RecordId());
        Requirement := Expected.Caption() + ' / ' + KeyHint;
        if not Actual.ReadPermission() then begin
            if Write then
                Error(ApplyBlockedErr);
            SetupManager.AddFinding(TempDiff, Requirement, true, PermissionLbl, ResolveLbl);
            exit(false);
        end;
        if Write then
            Actual.LockTable();
        Found := Actual.Get(Expected.RecordId());
        if Found then
            foreach FieldNo in MatchFields do begin
                ActualField := Actual.Field(FieldNo);
                ExpectedField := Expected.Field(FieldNo);
                if (ActualField.Value <> ExpectedField.Value) and (Difference = '') then
                    Difference := ExpectedField.Caption();
            end;
        if Difference <> '' then begin
            if Write then
                Error(ChangedErr, Requirement, Difference);
            SetupManager.AddFinding(TempDiff, Requirement, true, StrSubstNo(ConflictLbl, Difference), ResolveLbl);
            exit(false);
        end;
        if Found then begin
            if not Write then
                SetupManager.AddFinding(TempDiff, Requirement, false, ReuseLbl, NoChangeLbl);
            exit(false);
        end;
        if not AllowCreate or not HasSetupWritePermission(Actual.Number(), true) then begin
            if Write then
                Error(ApplyBlockedErr);
            if not AllowCreate then
                SetupManager.AddFinding(TempDiff, Requirement, true, PostedCompanyLbl, ResolveLbl)
            else
                SetupManager.AddFinding(TempDiff, Requirement, true, InsertPermissionLbl, PermissionActionLbl);
            exit(false);
        end;
        if not Write then
            SetupManager.AddFinding(TempDiff, Requirement, false, CreateLbl, ApplyActionLbl);
        exit(Write);
    end;

    local procedure CheckFoundation(EffectiveDate: Date; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        GL: Record "General Ledger Setup";
        Sales: Record "Sales & Receivables Setup";
        Purchases: Record "Purchases & Payables Setup";
        Inventory: Record "Inventory Setup";
        PaymentTerms: Record "Payment Terms";
        Journal: Record "Gen. Journal Template";
        Location: Record Location;
    begin
        GL.SecurityFiltering(SecurityFilter::Disallowed);
        Sales.SecurityFiltering(SecurityFilter::Disallowed);
        Purchases.SecurityFiltering(SecurityFilter::Disallowed);
        Inventory.SecurityFiltering(SecurityFilter::Disallowed);
        PaymentTerms.SecurityFiltering(SecurityFilter::Disallowed);
        Journal.SecurityFiltering(SecurityFilter::Disallowed);
        Location.SecurityFiltering(SecurityFilter::Disallowed);
        if GL.ReadPermission() and GL.Get() then
            CheckPresence(GL.TableCaption() + ' / ' + GL.FieldCaption("Amount Rounding Precision"),
              (GL."Amount Rounding Precision" > 0) and
              ((GL."Allow Posting From" = 0D) or (EffectiveDate >= GL."Allow Posting From")) and
              ((GL."Allow Posting To" = 0D) or (EffectiveDate <= GL."Allow Posting To")), TempDiff)
        else
            CheckPresence(GL.TableCaption(), false, TempDiff);
        if Sales.ReadPermission() and Sales.Get() then begin
            CheckSeries(Sales.FieldCaption("Customer Nos."), Sales."Customer Nos.", EffectiveDate, true, TempDiff);
            CheckSeries(Sales.FieldCaption("Invoice Nos."), Sales."Invoice Nos.", EffectiveDate, false, TempDiff);
            CheckSeries(Sales.FieldCaption("Posted Invoice Nos."), Sales."Posted Invoice Nos.", EffectiveDate, false, TempDiff);
            if Sales."Shipment on Invoice" then
                CheckSeries(Sales.FieldCaption("Posted Shipment Nos."), Sales."Posted Shipment Nos.", EffectiveDate, false, TempDiff);
        end else
            CheckPresence(Sales.TableCaption(), false, TempDiff);
        if Purchases.ReadPermission() and Purchases.Get() then begin
            CheckSeries(Purchases.FieldCaption("Vendor Nos."), Purchases."Vendor Nos.", EffectiveDate, true, TempDiff);
            CheckSeries(Purchases.FieldCaption("Invoice Nos."), Purchases."Invoice Nos.", EffectiveDate, false, TempDiff);
            CheckSeries(Purchases.FieldCaption("Posted Invoice Nos."), Purchases."Posted Invoice Nos.", EffectiveDate, false, TempDiff);
            if Purchases."Receipt on Invoice" then
                CheckSeries(Purchases.FieldCaption("Posted Receipt Nos."), Purchases."Posted Receipt Nos.", EffectiveDate, false, TempDiff);
        end else
            CheckPresence(Purchases.TableCaption(), false, TempDiff);
        if Inventory.ReadPermission() and Inventory.Get() then begin
            CheckSeries(Inventory.FieldCaption("Item Nos."), Inventory."Item Nos.", EffectiveDate, true, TempDiff);
            if Inventory."Location Mandatory" then begin
                Location.SetRange("Use As In-Transit", false);
                CheckPresence(Location.TableCaption(), Location.ReadPermission() and not Location.IsEmpty(), TempDiff);
            end;
        end else
            CheckPresence(Inventory.TableCaption(), false, TempDiff);
        CheckPresence(PaymentTerms.TableCaption(), PaymentTerms.ReadPermission() and not PaymentTerms.IsEmpty(), TempDiff);
        Journal.SetRange(Type, Journal.Type::General);
        CheckPresence(Journal.TableCaption(), Journal.ReadPermission() and not Journal.IsEmpty(), TempDiff);
    end;

    local procedure CheckSeries(Requirement: Text; SeriesCode: Code[20]; EffectiveDate: Date; ManualAllowed: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Series: Record "No. Series";
        Line: Record "No. Series Line";
        Valid: Boolean;
        LatestDate: Date;
    begin
        Series.SecurityFiltering(SecurityFilter::Disallowed);
        Line.SecurityFiltering(SecurityFilter::Disallowed);
        LatestDate := 0D;
        if Series.ReadPermission() and Line.ReadPermission() then
            if Series.Get(SeriesCode) then begin
                if Series."Default Nos." then begin
                    Line.SetRange("Series Code", SeriesCode);
                    Line.SetFilter("Starting Date", '..%1', EffectiveDate);
                    if Line.FindSet() then
                        repeat
                            if Line."Starting Date" >= LatestDate then begin
                                LatestDate := Line."Starting Date";
                                Valid := Line.Open and (Line."Starting No." <> '') and (Line."Increment-by No." > 0);
                            end;
                        until Line.Next() = 0;
                end;
                Valid := Valid or (ManualAllowed and Series."Manual Nos.");
            end;
        CheckPresence(Requirement, Valid, TempDiff);
    end;

    local procedure CheckExisting(var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Account: Record "G/L Account";
        GeneralMatrix: Record "General Posting Setup";
        VATSetup: Record "VAT Posting Setup";
        InventorySetup: Record "Inventory Posting Setup";
        FinanceCheck: Codeunit "BCSF Finance Setup Check";
    begin
        Account.SetRange(Blocked, false);
        Account.SetRange("Account Type", Account."Account Type"::Posting);
        GeneralMatrix.SetRange(Blocked, false);
        VATSetup.SetRange(Blocked, false);
        CheckPresence(Account.TableCaption(), Account.ReadPermission() and not Account.IsEmpty(), TempDiff);
        CheckPresence(GeneralMatrix.TableCaption(), GeneralMatrix.ReadPermission() and not GeneralMatrix.IsEmpty(), TempDiff);
        CheckPresence(VATSetup.TableCaption(), VATSetup.ReadPermission() and not VATSetup.IsEmpty(), TempDiff);
        CheckPresence(InventorySetup.TableCaption(), InventorySetup.ReadPermission() and not InventorySetup.IsEmpty(), TempDiff);
        FinanceCheck.Inspect(true, true, TempDiff);
        FinanceCheck.InspectTradeSetup(TempDiff);
    end;

    local procedure CheckPresence(Requirement: Text; Ready: Boolean; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        SetupManager: Codeunit "BCSF Setup Manager";
    begin
        if Ready then
            SetupManager.AddFinding(TempDiff, Requirement, false, ReuseLbl, NoChangeLbl)
        else
            SetupManager.AddFinding(TempDiff, Requirement, true, MissingFoundationLbl, ResolveLbl);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BCSF Snapshot Writer", 'OnCapturePartnerSetup', '', false, false)]
    local procedure CapturePartnerSetup(Mode: Enum "BCSF Finance Mode"; var Settings: JsonObject)
    var
        Sales: Record "Sales & Receivables Setup";
        Purchases: Record "Purchases & Payables Setup";
        Marketing: Record "Marketing Setup";
        GroupCode: Code[20];
    begin
        Sales.SecurityFiltering(SecurityFilter::Disallowed);
        Purchases.SecurityFiltering(SecurityFilter::Disallowed);
        Marketing.SecurityFiltering(SecurityFilter::Disallowed);
        if Marketing.ReadPermission() then
            if Marketing.Get() then begin
                Settings.Add('customerContactRelation', Marketing."Bus. Rel. Code for Customers");
                Settings.Add('vendorContactRelation', Marketing."Bus. Rel. Code for Vendors");
                Settings.Add('contactNoSeries', Marketing."Contact Nos.");
            end;
        if Sales.ReadPermission() then
            if Sales.Get() then
                Settings.Add('customerNoSeries', Sales."Customer Nos.");
        if Purchases.ReadPermission() then
            if Purchases.Get() then
                Settings.Add('vendorNoSeries', Purchases."Vendor Nos.");
        GroupCode := GetTestPostingGroup(Mode);
        ResolvePartnerDefaults(Settings, GroupCode);
        FreezePartnerAccount(Settings, true);
        FreezePartnerAccount(Settings, false);
        FreezePartnerTerms(Settings, 'cashTerms');
        FreezePartnerTerms(Settings, 'smallTerms');
        FreezePartnerTerms(Settings, 'mediumTerms');
        FreezePartnerTerms(Settings, 'largeTerms');
    end;

    local procedure ResolvePartnerDefaults(var Settings: JsonObject; PackageGroup: Code[20])
    var
        Country: Record "Country/Region";
        CustomerPostingGroup: Record "Customer Posting Group";
        VendorPostingGroup: Record "Vendor Posting Group";
        BusinessGroup: Record "Gen. Business Posting Group";
        VATGroup: Record "VAT Business Posting Group";
        GLAccount: Record "G/L Account";
        Contract: Codeunit "BCSF Contract JSON";
        CustomerCode: Code[20];
        VendorCode: Code[20];
        BusinessCode: Code[20];
        VATCode: Code[20];
    begin
        Country.SecurityFiltering(SecurityFilter::Disallowed);
        // Template defaults can be blank until this snapshot resolves the company values.
        if Contract.GetText(Settings, 'countryCode') = '' then
            if Country.Get('DE') then
                Settings.Replace('countryCode', 'DE')
            else
                if (PackageGroup = '') and Country.Get('GB') then
                    Settings.Replace('countryCode', 'GB');
        CustomerCode := PackageGroup;
        VendorCode := PackageGroup;
        BusinessCode := PackageGroup;
        VATCode := PackageGroup;
        if PackageGroup = '' then begin
            CustomerPostingGroup.SecurityFiltering(SecurityFilter::Disallowed);
            VendorPostingGroup.SecurityFiltering(SecurityFilter::Disallowed);
            BusinessGroup.SecurityFiltering(SecurityFilter::Disallowed);
            VATGroup.SecurityFiltering(SecurityFilter::Disallowed);
            GLAccount.SecurityFiltering(SecurityFilter::Disallowed);
            if CustomerPostingGroup.FindSet() then
                repeat
                    if (CustomerPostingGroup.Code <> 'BCSF-DEMO') and GLAccount.Get(CustomerPostingGroup."Receivables Account") then
                        if not GLAccount.Blocked and not GLAccount."Direct Posting" and (GLAccount."Account Type" = GLAccount."Account Type"::Posting) then
                            CustomerCode := CustomerPostingGroup.Code;
                until (CustomerPostingGroup.Next() = 0) or (CustomerCode <> '');
            if VendorPostingGroup.FindSet() then
                repeat
                    if (VendorPostingGroup.Code <> 'BCSF-DEMO') and GLAccount.Get(VendorPostingGroup."Payables Account") then
                        if not GLAccount.Blocked and not GLAccount."Direct Posting" and (GLAccount."Account Type" = GLAccount."Account Type"::Posting) then
                            VendorCode := VendorPostingGroup.Code;
                until (VendorPostingGroup.Next() = 0) or (VendorCode <> '');
            BusinessGroup.SetFilter("Code", '<>%1', 'BCSF-DEMO');
            VATGroup.SetFilter("Code", '<>%1', 'BCSF-DEMO');
            if BusinessGroup.FindFirst() then begin
                BusinessCode := BusinessGroup.Code;
                if not (BusinessGroup."Def. VAT Bus. Posting Group" in ['', 'BCSF-DEMO']) then
                    if VATGroup.Get(BusinessGroup."Def. VAT Bus. Posting Group") then
                        VATCode := VATGroup.Code;
            end;
            if VATCode = '' then
                if VATGroup.FindFirst() then
                    VATCode := VATGroup.Code;
        end;
        SetGroupDefault(Settings, 'customerPostingGroup', CustomerCode);
        SetGroupDefault(Settings, 'vendorPostingGroup', VendorCode);
        SetGroupDefault(Settings, 'genBusPostingGroup', BusinessCode);
        SetGroupDefault(Settings, 'vatBusPostingGroup', VATCode);
        SetTermDefault(Settings, 'cashTerms', 'NET00', true);
        SetTermDefault(Settings, 'smallTerms', 'NET14', false);
        SetTermDefault(Settings, 'mediumTerms', 'NET30', false);
        SetTermDefault(Settings, 'largeTerms', 'NET60', false);
    end;

    local procedure SetGroupDefault(var Settings: JsonObject; KeyName: Text; GroupCode: Code[20])
    var
        Contract: Codeunit "BCSF Contract JSON";
        Requested: Code[20];
    begin
        Requested := CopyStr(Contract.GetText(Settings, KeyName), 1, MaxStrLen(Requested));
        if (GetAppliedMode() = "BCSF Finance Mode"::Existing) and (Requested <> '') then
            if HasExistingGroup(KeyName, Requested) then
                exit;
        if Contract.GetText(Settings, KeyName) in ['', 'BCSF-DEMO', 'BCSF03', 'BCSF04', 'INLAND03', 'INLAND04'] then
            Settings.Replace(KeyName, GroupCode);
    end;

    local procedure HasExistingGroup(KeyName: Text; Code: Code[20]): Boolean
    var
        ExistingCustomerGroup: Record "Customer Posting Group";
        ExistingVendorGroup: Record "Vendor Posting Group";
        ExistingBusinessGroup: Record "Gen. Business Posting Group";
        ExistingVATBusinessGroup: Record "VAT Business Posting Group";
    begin
        ExistingCustomerGroup.SecurityFiltering(SecurityFilter::Disallowed);
        ExistingVendorGroup.SecurityFiltering(SecurityFilter::Disallowed);
        ExistingBusinessGroup.SecurityFiltering(SecurityFilter::Disallowed);
        ExistingVATBusinessGroup.SecurityFiltering(SecurityFilter::Disallowed);
        case KeyName of
            'customerPostingGroup': exit(ExistingCustomerGroup.Get(Code));
            'vendorPostingGroup': exit(ExistingVendorGroup.Get(Code));
            'genBusPostingGroup': exit(ExistingBusinessGroup.Get(Code));
            'vatBusPostingGroup': exit(ExistingVATBusinessGroup.Get(Code));
        end;
        exit(false);
    end;

    local procedure SetTermDefault(var Settings: JsonObject; KeyName: Text; Preferred: Code[10]; Immediate: Boolean)
    var
        Terms: Record "Payment Terms";
        Contract: Codeunit "BCSF Contract JSON";
        Requested: Code[20];
        BaseDate: Date;
        DueDate: Date;
    begin
        Terms.SecurityFiltering(SecurityFilter::Disallowed);
        Requested := CopyStr(Contract.GetText(Settings, KeyName), 1, MaxStrLen(Requested));
        if (Requested <> '') and Terms.Get(Requested) then
            exit;
        if (Requested <> '') and not (Requested in ['NET00', 'NET14', 'NET30', 'NET60']) then
            exit;
        if Terms.Get(Preferred) then begin
            Settings.Replace(KeyName, Preferred);
            exit;
        end;
        BaseDate := WorkDate();
        Terms.SetRange("Discount %", 0);
        if Terms.FindSet() then
            repeat
                DueDate := CalcDate(Terms."Due Date Calculation", BaseDate);
                if (DueDate >= BaseDate) and (not Immediate or (DueDate = BaseDate)) then begin
                    Settings.Replace(KeyName, Terms.Code);
                    exit;
                end;
            until Terms.Next() = 0;
    end;

    local procedure FreezePartnerAccount(var Settings: JsonObject; Customer: Boolean)
    var
        CustomerPostingGroup: Record "Customer Posting Group";
        VendorPostingGroup: Record "Vendor Posting Group";
        Contract: Codeunit "BCSF Contract JSON";
        GroupCode: Code[20];
    begin
        CustomerPostingGroup.SecurityFiltering(SecurityFilter::Disallowed);
        VendorPostingGroup.SecurityFiltering(SecurityFilter::Disallowed);
        if Customer then begin
            GroupCode := CopyStr(Contract.GetText(Settings, 'customerPostingGroup'), 1, MaxStrLen(GroupCode));
            if (GroupCode <> '') and CustomerPostingGroup.ReadPermission() then
                if CustomerPostingGroup.Get(GroupCode) then
                    Settings.Add('customerAccountNo', CustomerPostingGroup."Receivables Account");
        end else begin
            GroupCode := CopyStr(Contract.GetText(Settings, 'vendorPostingGroup'), 1, MaxStrLen(GroupCode));
            if (GroupCode <> '') and VendorPostingGroup.ReadPermission() then
                if VendorPostingGroup.Get(GroupCode) then
                    Settings.Add('vendorAccountNo', VendorPostingGroup."Payables Account");
        end;
    end;

    local procedure FreezePartnerTerms(var Settings: JsonObject; FieldName: Text)
    var
        Terms: Record "Payment Terms";
        Contract: Codeunit "BCSF Contract JSON";
        TermsCode: Code[10];
    begin
        TermsCode := CopyStr(Contract.GetText(Settings, FieldName), 1, MaxStrLen(TermsCode));
        Terms.SecurityFiltering(SecurityFilter::Disallowed);
        if (TermsCode <> '') and Terms.ReadPermission() then
            if Terms.Get(TermsCode) then
                Settings.Add(FieldName + 'Formula', Format(Terms."Due Date Calculation", 0, 9));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BCSF Snapshot Writer", 'OnCaptureFinancePackage', '', false, false)]
    local procedure CaptureFinance(var Mode: Enum "BCSF Finance Mode"; var Year: Integer; var PackageVersion: Code[20])
    var
        Package: Record "BCSF Finance Package";
    begin
        Mode := GetAppliedMode();
        if Mode = Mode::Existing then
            exit;
        Package.Get(PackageKeyTok);
        Year := Package."Reference Year";
        PackageVersion := Package.Version;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"BCSF Setup Manager", 'OnInspectFinancePackage', '', false, false)]
    local procedure CheckSnapshotFinance(Context: JsonObject; EffectiveDate: Date; var TempDiff: Record "BCSF Setup Diff" temporary)
    var
        Package: Record "BCSF Finance Package";
        TempPackageDiff: Record "BCSF Setup Diff" temporary;
        SetupManager: Codeunit "BCSF Setup Manager";
        Contract: Codeunit "BCSF Contract JSON";
        Mode: Enum "BCSF Finance Mode";
        Token: JsonToken;
        Targets: JsonToken;
        Target: JsonToken;
        Settings: JsonObject;
        MasterDataMode: Enum "BCSF Process Mode";
        InitializedMasterData: Boolean;
    begin
        if not Context.Get('financeMode', Token) then
            exit;
        Mode := "BCSF Finance Mode".FromInteger(Token.AsValue().AsInteger());
        if Context.Contains('companySetupVersion') then begin
            MasterDataMode := MasterDataMode::SetupAndMasterData;
            InitializedMasterData := Contract.GetInteger(Context, 'companySetupVersion') = 1;
            if Context.Get('targets', Targets) then
                foreach Target in Targets.AsArray() do
                    if (Contract.GetInteger(Target.AsObject(), 'quantity') > 0) and
                      (Contract.GetInteger(Target.AsObject(), 'processMode') <> MasterDataMode.AsInteger()) then
                        InitializedMasterData := false;
            if not Context.Contains('targets') then
                InitializedMasterData := false;
        end;
        if Mode = Mode::Existing then begin
            if InitializedMasterData then
                exit;
            // Historical version-1 captures keep their original prerequisites.
            if not Context.Get('partnerSetup', Token) then
                exit;
            Settings := Token.AsObject();
            if Contract.GetInteger(Settings, 'version') <> 2 then
                exit;
            Inspect(Mode, EffectiveDate, false, false, TempPackageDiff);
        end else begin
            if not Package.Get(PackageKeyTok) then begin
                SetupManager.AddFinding(TempDiff, Format(Mode), true, NotAppliedErr, ResolveLbl);
                exit;
            end;
            if (Package.Mode <> Mode) or (Package."Reference Year" <> Contract.GetInteger(Context, 'financeYear')) or
              (Package.Version <> Contract.GetCode(Context, 'financeVersion'))
            then begin
                SetupManager.AddFinding(TempDiff, Format(Mode), true, DifferentPackageLbl, ResolveLbl);
                exit;
            end;
            if InitializedMasterData then
                exit;
            Inspect(Mode, EffectiveDate, false, false, TempPackageDiff);
            if Package.Version <> '1.0.0' then
                CheckFoundation(EffectiveDate, TempPackageDiff);
        end;
        if TempPackageDiff.FindSet() then
            repeat
                if TempPackageDiff.Blocked or (TempPackageDiff.Finding = CreateLbl) then
                    SetupManager.AddFinding(TempDiff, TempPackageDiff.Requirement, true, TempPackageDiff.Finding, TempPackageDiff.Action);
            until TempPackageDiff.Next() = 0;
    end;

    [EventSubscriber(ObjectType::Table, Database::"BCSF Finance Package", 'OnBeforeInsertEvent', '', false, false)]
    local procedure CheckPackageInsert(var Rec: Record "BCSF Finance Package"; RunTrigger: Boolean)
    var
        TempDiff: Record "BCSF Setup Diff" temporary;
        Guard: Codeunit "BCSF Environment Guard";
    begin
        if Rec.IsTemporary() then
            exit;
        Guard.EnsureCanConfigure(Rec.CurrentCompany());
        Rec.TestField("Primary Key", PackageKeyTok);
        Rec.TestField("Reference Year", 2026);
        Rec.TestField(Version, VersionTok);
        if not (Rec.Mode in [Rec.Mode::SKR03, Rec.Mode::SKR04]) then
            Error(ApplyBlockedErr);
        if not Preview(Rec.Mode, TempDiff) then
            Error(ApplyBlockedErr);
        TempDiff.SetRange(Finding, CreateLbl);
        if not TempDiff.IsEmpty() then
            Error(ApplyBlockedErr);
    end;

    [EventSubscriber(ObjectType::Table, Database::"BCSF Finance Package", 'OnBeforeModifyEvent', '', false, false)]
    local procedure CheckPackageModify(var Rec: Record "BCSF Finance Package"; var xRec: Record "BCSF Finance Package"; RunTrigger: Boolean)
    begin
        if not Rec.IsTemporary() then
            Error(ApplyBlockedErr);
    end;

    [EventSubscriber(ObjectType::Table, Database::"BCSF Finance Package", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure CheckPackageDelete(var Rec: Record "BCSF Finance Package"; RunTrigger: Boolean)
    begin
        if not Rec.IsTemporary() then
            Error(ApplyBlockedErr);
    end;

    [EventSubscriber(ObjectType::Table, Database::"BCSF Finance Package", 'OnBeforeRenameEvent', '', false, false)]
    local procedure CheckPackageRename(var Rec: Record "BCSF Finance Package"; var xRec: Record "BCSF Finance Package"; RunTrigger: Boolean)
    begin
        if not Rec.IsTemporary() then
            Error(ApplyBlockedErr);
    end;

    var
        UsePackageQst: Label 'Company setup stopped at %1. %2 %3', Comment = '%1 = requirement, %2 = error cause, %3 = next action';
        PackageKeyTok: Label 'APPLIED', Locked = true;
        AutomaticCostErr: Label 'Posted company scenarios require automatic inventory cost posting. Existing posted activity prevents changing this policy automatically. Review Inventory Setup or use a fresh sandbox company.';
        OperatingLbl: Label 'Operating statement (limited test scope)';
        GrossLbl: Label 'Gross operating result';
        ReconcileLbl: Label 'Reconciliation difference (expected zero)';
        VersionTok: Label '5.0.0', Locked = true;
        PackageLbl: Label '%1 / reference year %2 / package version %3', Comment = '%1 = package name, %2 = reference year, %3 = package version';
        SourceLbl: Label 'DATEV standard chart of accounts 2026 (SKR03 article 11174, SKR04 article 11175) with the packaged accounts, posting groups and matrices.';
        TestOnlyLbl: Label 'For sandbox tests only. The posting groups, matrices and reports cover the supported trade scenarios, not statutory reporting.';
        InsertPermissionLbl: Label 'Creating this missing setup record requires effective read and insert permissions. Full delete permission is not required.';
        PermissionActionLbl: Label 'Have an administrator review effective table permissions and license rights in this test company. Scenario Factory does not grant standard setup permissions. Run Initialize Company again after correction.';
        PermissionLbl: Label 'Required standard read or write permission is missing.';
        ResolveLbl: Label 'Review the standard BC setup or permissions before applying. No existing setup will be overwritten.';
        DifferentPackageLbl: Label 'A different chart or package version is already recorded in this company.';
        PostedCompanyLbl: Label 'The company already has G/L entries. Initial installation or creation of missing package records is blocked.';
        ReuseLbl: Label 'Reuse existing record';
        NoChangeLbl: Label 'No change';
        ConflictLbl: Label 'Existing record conflicts in field %1.', Comment = '%1 = field caption';
        ChangedErr: Label 'Setup changed since review. %1 has a conflict in field %2. No package changes were kept.', Comment = '%1 = record, %2 = field caption';
        ApplyBlockedErr: Label 'Company setup could not be completed. Review setup and permissions for the current sandbox company.';
        CreateLbl: Label 'Create missing record';
        ApplyActionLbl: Label 'Create only when you explicitly apply the reviewed package.';
        ExtraLinesLbl: Label 'The report definition contains additional rows or columns outside the package.';
        MissingFoundationLbl: Label 'Required standard setup is missing, not visible or not usable on the selected date.';
        NotAppliedErr: Label 'The chart of accounts captured for this run is not initialized in the current company.';
        TestGroupLbl: Label 'Domestic trade 19%';
        AssetsLbl: Label 'Total Assets';
        LiabEquityLbl: Label 'Total Liabilities and Equity';
        ProfitLbl: Label 'Result (credit balance is negative)';
        BalanceLbl: Label 'Scenario Factory Test Balance Sheet';
        IncomeLbl: Label 'Scenario Factory Test Income Statement';
        AmountLbl: Label 'Actual Amount';
        CashLbl: Label 'Cash';
        BankLbl: Label 'Bank';
        ReceivableLbl: Label 'Trade Receivables';
        PayableLbl: Label 'Trade Payables';
        StockLbl: Label 'Merchandise Inventory';
        InputVATLbl: Label 'Input VAT 19%';
        OutputVATLbl: Label 'Output VAT 19%';
        EquityLbl: Label 'Share Capital';
        SalesLbl: Label 'Domestic Sales 19%';
        PurchasesLbl: Label 'Merchandise Purchases 19%';
        CostLbl: Label 'Merchandise Cost and Stock Change';
        ExpenseLbl: Label 'Other Operating Expense';
        OfficeLbl: Label 'Office Supplies';
        EuGroupLbl: Label 'EU business partner (simplified test setup, 0% VAT)';
        ThirdGroupLbl: Label 'Third country (simplified test setup, 0% VAT)';
        ReducedGroupLbl: Label 'Domestic reduced rate 7%';
        ZeroGroupLbl: Label 'Domestic tax-free / 0%';
        ServiceGroupLbl: Label 'Services and expenses 19%';
        InputVAT7Lbl: Label 'Input VAT 7%';
        OutputVAT7Lbl: Label 'Output VAT 7%';
        Sales7Lbl: Label 'Domestic Sales 7%';
        Sales0Lbl: Label 'Tax-exempt Sales';
        Purchases7Lbl: Label 'Merchandise Purchases 7%';
        RentLbl: Label 'Rent';
        InterimStockLbl: Label 'Inventory interim account';
        AccrualLbl: Label 'Inventory accrual account';
}
