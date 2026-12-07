namespace BCScenarioFactory.Projects;

using BCScenarioFactory.DataGeneration;
using BCScenarioFactory.Finance;
using Microsoft.Finance.GeneralLedger.Account;
using Microsoft.Finance.GeneralLedger.Ledger;
using Microsoft.Finance.GeneralLedger.Setup;
using Microsoft.Finance.VAT.Setup;
using Microsoft.Inventory.Item;
using Microsoft.Inventory.Location;
using Microsoft.Inventory.Setup;
using Microsoft.Projects.Project.Job;
using Microsoft.Projects.Project.Ledger;
using Microsoft.Projects.Project.Planning;
using Microsoft.Purchases.Document;
using Microsoft.Purchases.History;
using Microsoft.Purchases.Payables;
using Microsoft.Purchases.Posting;
using Microsoft.Purchases.Setup;
using Microsoft.Purchases.Vendor;
using Microsoft.Sales.Customer;
using Microsoft.Sales.Document;
using Microsoft.Sales.History;
using Microsoft.Sales.Posting;
using Microsoft.Sales.Receivables;
using Microsoft.Sales.Setup;

/// <summary>
/// Project purchases and project billing of the company projects, exclusively through standard purchase, invoice
/// transfer and posting logic. Every posting is preceded by a read-only preflight; an unsuitable case keeps the
/// unposted document or nothing at all and registers a documented skip.
/// </summary>
codeunit 90498 "BCSF Project Transactions"
{
  Access = Internal;

  /// <summary>Order for the material planning line. Receive percent 0 keeps an open order, 100 receives and invoices all.</summary>
  [CommitBehavior(CommitBehavior::Error)]
  procedure Purchase(RunId: Guid; BatchId: Guid; LogicalKey: Integer; JobId: Guid; var PlanningLine: Record "Job Planning Line"; Vendor: Record Vendor; OrderDate: Date; ExpectedDate: Date; PostingDate: Date; ReceivePercent: Integer)
  var
    Job: Record Job;
    Item: Record Item;
    Header: Record "Purchase Header";
    Line: Record "Purchase Line";
    Invoice: Record "Purch. Inv. Header";
    Receipt: Record "Purch. Rcpt. Header";
    PurchasePost: Codeunit "Purch.-Post";
    Registry: Codeunit "BCSF Record Registry";
    LocationCode: Code[10];
    Quantity: Decimal;
    HeaderId: Guid;
    ParentId: Guid;
  begin
    Job.Get(PlanningLine."Job No.");
    Item.Get(PlanningLine."No.");
    if not TryPurchaseDocument(Vendor, Item) or not FindLocation(LocationCode) then begin
      ClearLastError();
      Skip(RunId, BatchId, LogicalKey, JobId, Job, 'PROJPURCH-SKIP');
      exit;
    end;
    Header.Init();
    Header.SetHideValidationDialog(true);
    Header."Document Type" := Header."Document Type"::Order;
    Header."Posting Date" := PostingDate;
    Header.Insert(true);
    Header.Validate("Buy-from Vendor No.", Vendor."No.");
    Header.Validate("Posting Date", PostingDate);
    Header.Validate("Document Date", OrderDate);
    Header.Validate("Order Date", OrderDate);
    Header.Validate("Expected Receipt Date", ExpectedDate);
    if LocationCode <> '' then
      Header.Validate("Location Code", LocationCode);
    Header.Validate("Vendor Invoice No.", Header."No.");
    Header.Modify(true);
    HeaderId := Header.SystemId;
    Line.Init();
    Line.Validate("Document Type", Header."Document Type");
    Line.Validate("Document No.", Header."No.");
    Line.Validate("Line No.", 10000);
    Line.Insert(true);
    Line.Validate(Type, Line.Type::Item);
    Line.Validate("No.", Item."No.");
    if LocationCode <> '' then
      Line.Validate("Location Code", LocationCode);
    Line.Validate("Unit of Measure Code", PlanningLine."Unit of Measure Code");
    Line.Validate(Quantity, PlanningLine.Quantity);
    Line.Validate("Direct Unit Cost", PlanningLine."Unit Cost");
    Line.Validate("Job No.", Job."No.");
    Line.Validate("Job Task No.", PlanningLine."Job Task No.");
    // With usage link the existing planning line is consumed; without it no line type, so no second budget line arises.
    if Job."Apply Usage Link" then
      Line.Validate("Job Planning Line No.", PlanningLine."Line No.");
    Line.Validate("Expected Receipt Date", ExpectedDate);
    Line.Modify(true);

    Quantity := Round(Line.Quantity * ReceivePercent / 100, 1, '>');
    if Quantity > Line.Quantity then
      Quantity := Line.Quantity;
    if (Quantity > 0) and not TryPurchasePosting(Vendor, Item, Job, LocationCode) then begin
      ClearLastError();
      Skip(RunId, BatchId, LogicalKey, JobId, Job, 'PROJPURCH-SKIP');
      Quantity := 0;
    end;
    if Quantity = 0 then begin
      Registry.RegisterResult(RunId, 'PROJECT', LogicalKey, 'PORDER', BatchId, Header.RecordId(), JobId);
      exit;
    end;
    Line.Validate("Qty. to Receive", Quantity);
    Line.Validate("Qty. to Invoice", Quantity);
    Line.Modify(true);
    Header.Receive := true;
    Header.Invoice := true;
    PurchasePost.SetSuppressCommit(true);
    PurchasePost.Run(Header);
    Invoice.Get(Header."Last Posting No.");
    Receipt.Get(Header."Last Receiving No.");
    ParentId := Registry.RegisterResult(RunId, 'PROJECT', LogicalKey, 'PINVOICE', BatchId, Invoice.RecordId(), JobId);
    Registry.RegisterResult(RunId, 'PROJECT', LogicalKey, 'PRECEIPT', BatchId, Receipt.RecordId(), ParentId);
    if Header.GetBySystemId(HeaderId) then
      Registry.RegisterResult(RunId, 'PROJECT', LogicalKey, 'PORDER', BatchId, Header.RecordId(), ParentId);
    RegisterVendorEvidence(RunId, BatchId, LogicalKey, ParentId, Invoice);
  end;

  /// <summary>Standard transfer of the prepared billable quantities to a sales invoice, optionally posted.</summary>
  [CommitBehavior(CommitBehavior::Error)]
  procedure Bill(RunId: Guid; BatchId: Guid; LogicalKey: Integer; JobId: Guid; Job: Record Job; InvoiceDate: Date; Post: Boolean)
  var
    PlanningLine: Record "Job Planning Line";
    PlanningInvoice: Record "Job Planning Line Invoice";
    Customer: Record Customer;
    Header: Record "Sales Header";
    Posted: Record "Sales Invoice Header";
    Shipment: Record "Sales Shipment Header";
    Credit: Record "Sales Cr.Memo Header";
    Receipt: Record "Return Receipt Header";
    CreateInvoice: Codeunit "Job Create-Invoice";
    SalesPost: Codeunit "Sales-Post";
    Registry: Codeunit "BCSF Record Registry";
    ParentId: Guid;
  begin
    PlanningLine.SetRange("Job No.", Job."No.");
    PlanningLine.SetRange("Contract Line", true);
    PlanningLine.SetFilter("Qty. to Transfer to Invoice", '>0');
    if not PlanningLine.FindSet() then
      exit;
    Customer.Get(Job."Bill-to Customer No.");
    repeat
      if not TryBilling(Customer, PlanningLine, Post) then begin
        ClearLastError();
        Skip(RunId, BatchId, LogicalKey, JobId, Job, 'PROJBILL-SKIP');
        exit;
      end;
    until PlanningLine.Next() = 0;
    PlanningLine.FindSet();
    CreateInvoice.CreateSalesInvoiceLines(Job."No.", PlanningLine, '', true, InvoiceDate, InvoiceDate, false);
    PlanningInvoice.SetRange("Job No.", Job."No.");
    PlanningInvoice.SetRange("Document Type", PlanningInvoice."Document Type"::Invoice);
    PlanningInvoice.FindFirst();
    Header.Get(Header."Document Type"::Invoice, PlanningInvoice."Document No.");
    Header."External Document No." := Job."No.";
    Header.Modify(true);
    if not Post then begin
      Registry.RegisterResult(RunId, 'PROJECT', LogicalKey, 'SINVOICE', BatchId, Header.RecordId(), JobId);
      exit;
    end;
    SalesPost.SetSuppressCommit(true);
    SalesPost.Run(Header);
    SalesPost.GetGlobaDocumentsHeaders(Shipment, Posted, Credit, Receipt);
    Posted.TestField("No.");
    ParentId := Registry.RegisterResult(RunId, 'PROJECT', LogicalKey, 'SINVOICE', BatchId, Posted.RecordId(), JobId);
    RegisterCustomerEvidence(RunId, BatchId, LogicalKey, ParentId, Posted);
  end;

  local procedure Skip(RunId: Guid; BatchId: Guid; LogicalKey: Integer; JobId: Guid; Job: Record Job; ArtifactCode: Code[30])
  var
    Registry: Codeunit "BCSF Record Registry";
  begin
    Registry.RegisterResult(RunId, 'PROJECT', LogicalKey, ArtifactCode, BatchId, Job.RecordId(), JobId, 'SOURCE');
  end;

  [TryFunction]
  local procedure TryPurchaseDocument(Vendor: Record Vendor; Item: Record Item)
  var
    General: Record "General Posting Setup";
    VAT: Record "VAT Posting Setup";
    Variant: Record "Item Variant";
    Setup: Record "Purchases & Payables Setup";
  begin
    Vendor.TestField(Blocked, Vendor.Blocked::" ");
    Vendor.TestField("Currency Code", '');
    Vendor.TestField("IC Partner Code", '');
    Vendor.TestField("Pay-to Vendor No.", '');
    Item.TestField(Blocked, false);
    Item.TestField("Purchasing Blocked", false);
    Item.TestField("Item Tracking Code", '');
    Variant.SetRange("Item No.", Item."No.");
    if not Variant.IsEmpty() then
      Error('');
    General.Get(Vendor."Gen. Bus. Posting Group", Item."Gen. Prod. Posting Group");
    General.TestField(Blocked, false);
    VAT.Get(Vendor."VAT Bus. Posting Group", Item."VAT Prod. Posting Group");
    VAT.TestField(Blocked, false);
    Setup.Get();
    Setup.TestField("Order Nos.");
  end;

  [TryFunction]
  local procedure TryPurchasePosting(Vendor: Record Vendor; Item: Record Item; Job: Record Job; LocationCode: Code[10])
  var
    General: Record "General Posting Setup";
    Inventory: Record "Inventory Posting Setup";
    VendorGroup: Record "Vendor Posting Group";
    Customer: Record Customer;
    Setup: Record "Purchases & Payables Setup";
    Foundation: Codeunit "BCSF Demo Partner Setup";
  begin
    General.Get(Vendor."Gen. Bus. Posting Group", Item."Gen. Prod. Posting Group");
    CheckAccount(General."Purch. Account");
    CheckAccount(General."Direct Cost Applied Account");
    // The standard consumes the received goods on the project in the same posting.
    Customer.Get(Job."Bill-to Customer No.");
    General.Get(Customer."Gen. Bus. Posting Group", Item."Gen. Prod. Posting Group");
    CheckAccount(General."COGS Account");
    Inventory.Get(LocationCode, Item."Inventory Posting Group");
    CheckAccount(Inventory."Inventory Account");
    VendorGroup.Get(Vendor."Vendor Posting Group");
    CheckAccount(VendorGroup."Payables Account");
    Setup.Get();
    Setup.TestField("Posted Invoice Nos.");
    Setup.TestField("Posted Receipt Nos.");
    Foundation.CheckInvoiceRounding(false, Vendor."Vendor Posting Group");
  end;

  [TryFunction]
  local procedure TryBilling(Customer: Record Customer; PlanningLine: Record "Job Planning Line"; Post: Boolean)
  var
    General: Record "General Posting Setup";
    VAT: Record "VAT Posting Setup";
    CustomerGroup: Record "Customer Posting Group";
    Setup: Record "Sales & Receivables Setup";
    Item: Record Item;
    Foundation: Codeunit "BCSF Demo Partner Setup";
    VATGroup: Code[20];
  begin
    Customer.TestField(Blocked, Customer.Blocked::" ");
    Customer.TestField("Bill-to Customer No.", '');
    if PlanningLine.Type = PlanningLine.Type::Item then begin
      Item.Get(PlanningLine."No.");
      VATGroup := Item."VAT Prod. Posting Group";
    end else
      VATGroup := ResourceVATGroup(PlanningLine."No.");
    General.Get(Customer."Gen. Bus. Posting Group", PlanningLine."Gen. Prod. Posting Group");
    General.TestField(Blocked, false);
    VAT.Get(Customer."VAT Bus. Posting Group", VATGroup);
    VAT.TestField(Blocked, false);
    Setup.Get();
    Setup.TestField("Invoice Nos.");
    if not Post then
      exit;
    Setup.TestField("Posted Invoice Nos.");
    CheckAccount(General."Sales Account");
    CustomerGroup.Get(Customer."Customer Posting Group");
    CheckAccount(CustomerGroup."Receivables Account");
    Foundation.CheckInvoiceRounding(true, Customer."Customer Posting Group");
  end;

  local procedure ResourceVATGroup(ResourceNo: Code[20]): Code[20]
  var
    Resource: Record Microsoft.Projects.Resources.Resource.Resource;
  begin
    Resource.Get(ResourceNo);
    Resource.TestField("VAT Prod. Posting Group");
    exit(Resource."VAT Prod. Posting Group");
  end;

  local procedure CheckAccount(AccountNo: Code[20])
  var
    Account: Record "G/L Account";
  begin
    Account.Get(AccountNo);
    Account.TestField("Account Type", Account."Account Type"::Posting);
    Account.TestField(Blocked, false);
  end;

  /// <summary>No location unless the company makes it mandatory; then a location without warehouse handling.</summary>
  local procedure FindLocation(var LocationCode: Code[10]): Boolean
  var
    Setup: Record "Inventory Setup";
    Location: Record Location;
  begin
    LocationCode := '';
    Setup.Get();
    if not Setup."Location Mandatory" then
      exit(true);
    Location.SetRange("Use As In-Transit", false);
    Location.SetRange("Require Receive", false);
    Location.SetRange("Require Put-away", false);
    Location.SetRange("Directed Put-away and Pick", false);
    Location.SetRange("Bin Mandatory", false);
    if not Location.FindFirst() then
      exit(false);
    LocationCode := Location.Code;
    exit(true);
  end;

  local procedure RegisterVendorEvidence(RunId: Guid; BatchId: Guid; LogicalKey: Integer; ParentId: Guid; Invoice: Record "Purch. Inv. Header")
  var
    Ledger: Record "Vendor Ledger Entry";
    Registry: Codeunit "BCSF Record Registry";
  begin
    Ledger.Get(Invoice."Vendor Ledger Entry No.");
    Registry.RegisterResult(RunId, 'PROJECT', LogicalKey, 'VENDENTRY', BatchId, Ledger.RecordId(), ParentId);
    RegisterGL(RunId, BatchId, LogicalKey, ParentId, Ledger."Transaction No.", Invoice."No.");
  end;

  local procedure RegisterCustomerEvidence(RunId: Guid; BatchId: Guid; LogicalKey: Integer; ParentId: Guid; Invoice: Record "Sales Invoice Header")
  var
    Ledger: Record "Cust. Ledger Entry";
    Registry: Codeunit "BCSF Record Registry";
  begin
    Ledger.Get(Invoice."Cust. Ledger Entry No.");
    Registry.RegisterResult(RunId, 'PROJECT', LogicalKey, 'CUSTENTRY', BatchId, Ledger.RecordId(), ParentId);
    RegisterGL(RunId, BatchId, LogicalKey, ParentId, Ledger."Transaction No.", Invoice."No.");
  end;

  local procedure RegisterGL(RunId: Guid; BatchId: Guid; LogicalKey: Integer; ParentId: Guid; TransactionNo: Integer; DocumentNo: Code[20])
  var
    GL: Record "G/L Entry";
    Registry: Codeunit "BCSF Record Registry";
  begin
    GL.SetCurrentKey("Transaction No.");
    GL.SetRange("Transaction No.", TransactionNo);
    GL.SetRange("Document No.", DocumentNo);
    if GL.FindSet() then
      repeat
        Registry.RegisterResult(RunId, 'PROJECT', LogicalKey, CopyStr('GL-' + Format(GL."Entry No.", 0, 9), 1, 30), BatchId, GL.RecordId(), ParentId);
      until GL.Next() = 0;
  end;
}
