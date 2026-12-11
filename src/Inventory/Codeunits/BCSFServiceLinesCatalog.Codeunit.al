namespace BCScenarioFactory.Inventory;

using BCScenarioFactory.Core;
using BCScenarioFactory.ScenarioManagement;

/// <summary>
/// Service items for mixed sales documents (SF-069A): the service and construction packages in version 5 append four
/// non-inventory service items (flat fees and labour) behind their stock assortment. Sales documents of these packages
/// combine stock lines with one service line; purchases and project material only ever use the stock range.
/// Layout: item numbers 1 to (total - 4) are stock items, the last four item numbers are services. Version 4 of both
/// packages is unchanged (stock only) and never produces a service line.
/// </summary>
codeunit 90502 "BCSF Service Lines Catalog"
{
  Access = Internal;

  procedure ServiceItemCount(): Integer
  begin
    exit(4);
  end;

  /// <summary>True for runs that own their items (no captured master pool) of a mixed-document package version.</summary>
  procedure ActiveFor(Context: JsonObject): Boolean
  var
    Contract: Codeunit "BCSF Contract JSON";
  begin
    if Context.Contains('masterDataSource') then
      exit(false);
    exit(Applies(Contract.GetText(Context, 'profileCode'), Contract.GetText(Context, 'profileVersion')));
  end;

  procedure Applies(Profile: Text; Version: Text): Boolean
  begin
    exit((Version = '5') and (Profile in ['SERVICE', 'CONSTRUCTION']));
  end;

  /// <summary>Number of stock items of the run. Equals the item target for packages without service items.</summary>
  procedure StockItemCount(Context: JsonObject): Integer
  var
    ItemSetup: Codeunit "BCSF Item Setup";
    Total: Integer;
  begin
    Total := ItemSetup.Quantity(Context, "BCSF Entity Type"::Item);
    if ActiveFor(Context) then
      exit(Total - ServiceItemCount());
    exit(Total);
  end;

  /// <summary>Item number of the service item for a sales line: deterministic, independent of batches and run ids.</summary>
  procedure ServiceItemKey(Context: JsonObject; SalesKey: Integer; LineIndex: Integer): Integer
  begin
    exit(StockItemCount(Context) + 1 + ((SalesKey + LineIndex) mod ServiceItemCount()));
  end;

  procedure IsServiceKey(Context: JsonObject; LogicalKey: Integer): Boolean
  var
    Contract: Codeunit "BCSF Contract JSON";
  begin
    if not Applies(Contract.GetText(Context, 'profileCode'), Contract.GetText(Context, 'profileVersion')) then
      exit(false);
    // Stock assortments of both packages start at 24 items, so the lower item numbers never need the item target.
    if LogicalKey <= 24 then
      exit(false);
    if not Context.Contains('targets') then
      exit(false);
    exit(LogicalKey > StockItemCount(Context));
  end;

  procedure BuildValues(Context: JsonObject; LogicalKey: Integer): JsonObject
  var
    Contract: Codeunit "BCSF Contract JSON";
    Service: Codeunit "BCSF Service Catalog";
    Construction: Codeunit "BCSF Construction Catalog";
    Result: JsonObject;
    Attributes: JsonArray;
    Attribute: JsonObject;
    German: Boolean;
    Row: Integer;
    Name: Text;
    Cost: Decimal;
    Price: Decimal;
    RootCode: Code[10];
  begin
    German := Contract.GetInteger(Context, 'dataLanguage') = 1;
    Row := 1 + ((LogicalKey - 1 - StockItemCount(Context)) mod ServiceItemCount());
    if Contract.GetText(Context, 'profileCode') = 'SERVICE' then begin
      RootCode := Service.RootCode();
      case Row of
        1:
          begin
            Name := Choose(German, 'Wartungspauschale (Einsatz)', 'Maintenance flat fee (visit)');
            Cost := 55;
            Price := 95;
          end;
        2:
          begin
            Name := Choose(German, 'Anfahrtspauschale (Einsatz)', 'Call-out fee (visit)');
            Cost := 22;
            Price := 39;
          end;
        3:
          begin
            Name := Choose(German, 'Inbetriebnahme und Funktionsprüfung (Einsatz)', 'Commissioning and function test (visit)');
            Cost := 80;
            Price := 145;
          end;
        4:
          begin
            Name := Choose(German, 'Störungsbehebung vor Ort (Einsatz)', 'On-site fault repair (visit)');
            Cost := 95;
            Price := 165;
          end;
      end;
    end else begin
      RootCode := Construction.RootCode();
      case Row of
        1:
          begin
            Name := Choose(German, 'Montage und Einbau (Einsatz)', 'Installation and fitting (visit)');
            Cost := 60;
            Price := 110;
          end;
        2:
          begin
            Name := Choose(German, 'Anlieferung und Baustellenlogistik (Einsatz)', 'Delivery and site logistics (visit)');
            Cost := 35;
            Price := 65;
          end;
        3:
          begin
            Name := Choose(German, 'Aufmaß und Bauleitung (Einsatz)', 'Site survey and supervision (visit)');
            Cost := 90;
            Price := 160;
          end;
        4:
          begin
            Name := Choose(German, 'Entsorgung und Baustellenreinigung (Einsatz)', 'Disposal and site cleaning (visit)');
            Cost := 40;
            Price := 75;
          end;
      end;
    end;
    Result.Add('description', Name);
    Result.Add('itemType', 'service');
    Result.Add('family', 0);
    Result.Add('category', RootCode);
    Result.Add('vatRate', 19);
    Result.Add('cost', Cost);
    Result.Add('price', Price);
    Result.Add('packQuantity', 1);
    Attribute.Add('name', Choose(German, 'Leistungsart', 'Service type'));
    Attribute.Add('value', Choose(German, 'Dienstleistung', 'Service'));
    Attribute.Add('role', 'SERVICE');
    Attributes.Add(Attribute);
    Result.Add('attributes', Attributes);
    exit(Result);
  end;

  local procedure Choose(German: Boolean; GermanValue: Text; EnglishValue: Text): Text
  begin
    if German then
      exit(GermanValue);
    exit(EnglishValue);
  end;
}
