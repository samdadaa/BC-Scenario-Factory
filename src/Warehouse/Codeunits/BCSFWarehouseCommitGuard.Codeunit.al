namespace BCScenarioFactory.Warehouse;

using Microsoft.Warehouse.Request;

/// <summary>
/// The standard report "Get Source Documents" commits after creating the receipt header unless SuppressCommit is set, and
/// "Get Source Doc. Inbound" offers no way to set it. This manually bound subscriber sets it for the single call that creates
/// the warehouse receipt of a generated purchase order, so the batch transaction stays intact. Bound only around that call.
/// </summary>
codeunit 90494 "BCSF Warehouse Commit Guard"
{
  Access = Internal;
  EventSubscriberInstance = Manual;

  [EventSubscriber(ObjectType::Codeunit, Codeunit::"Get Source Doc. Inbound", 'OnBeforeGetSourceDocumentsRun', '', false, false)]
  local procedure SuppressCommit(var GetSourceDocuments: Report "Get Source Documents"; var WarehouseRequest: Record "Warehouse Request")
  begin
    GetSourceDocuments.SetSuppressCommit(true);
  end;
}
