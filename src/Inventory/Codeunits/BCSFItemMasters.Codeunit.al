namespace BCScenarioFactory.Inventory;

using BCScenarioFactory.Core;
using BCScenarioFactory.DataGeneration;
using Microsoft.Inventory.Item;
using Microsoft.Inventory.Item.Attribute;

codeunit 90480 "BCSF Item Masters"
{
  Access = Internal;

  procedure CreateCategories(Context: JsonObject; RunId: Guid; BatchId: Guid)
  var
    Catalog: Codeunit "BCSF Item Catalog";
    Drugstore: Codeunit "BCSF Drugstore Catalog";
    Consulting: Codeunit "BCSF Consulting Catalog";
    Construction: Codeunit "BCSF Construction Catalog";
    ServicePackage: Codeunit "BCSF Service Catalog";
    DistributionPackage: Codeunit "BCSF Distribution Catalog";
    ManufacturingPackage: Codeunit "BCSF Manufacturing Catalog";
    Contract: Codeunit "BCSF Contract JSON";
    German: Boolean;
    IsWholesaleV5: Boolean;
    RootId: Guid;
    CategoryId: Guid;
  begin
    German := Contract.GetInteger(Context, 'dataLanguage') = 1;
    if Drugstore.Supports(Contract.GetText(Context, 'profileCode'), Contract.GetText(Context, 'profileVersion')) then begin
      CreateDrugstoreCategories(RunId, BatchId, German);
      exit;
    end;
    if Consulting.Supports(Contract.GetText(Context, 'profileCode'), Contract.GetText(Context, 'profileVersion')) then begin
      CreateConsultingCategories(RunId, BatchId, German);
      exit;
    end;
    if Construction.Supports(Contract.GetText(Context, 'profileCode'), Contract.GetText(Context, 'profileVersion')) then begin
      CreateConstructionCategories(RunId, BatchId, German);
      exit;
    end;
    if ServicePackage.Supports(Contract.GetText(Context, 'profileCode'), Contract.GetText(Context, 'profileVersion')) then begin
      CreateServiceCategories(RunId, BatchId, German);
      exit;
    end;
    if DistributionPackage.Supports(Contract.GetText(Context, 'profileCode'), Contract.GetText(Context, 'profileVersion')) then begin
      CreateDistributionCategories(RunId, BatchId, German);
      exit;
    end;
    if ManufacturingPackage.Supports(Contract.GetText(Context, 'profileCode'), Contract.GetText(Context, 'profileVersion')) then begin
      CreateManufacturingCategories(RunId, BatchId, German);
      exit;
    end;
    // Wholesale v5 allows materials to vary within each category.
    // Do not inherit a fixed material from the item category.
    IsWholesaleV5 := (Contract.GetText(Context, 'profileCode') = 'TRADE') and
      (Contract.GetText(Context, 'profileVersion') in ['5', '6']);
    RootId := NewCategory(RunId, BatchId, 'TECH', '', Catalog.Choose(German, 'Installationstechnik', 'Installation supplies'), RootId);
    CategoryId := NewCategory(RunId, BatchId, 'FITTINGS', 'TECH', Catalog.Choose(German, 'Verbindungstechnik', 'Fittings'), RootId);
    if not IsWholesaleV5 then
      AssignMaterial(Context, RunId, BatchId, 'FITTINGS', Catalog.Choose(German, 'Messing', 'Brass'), CategoryId);
    CategoryId := NewCategory(RunId, BatchId, 'VALVES', 'TECH', Catalog.Choose(German, 'Armaturen', 'Valves'), RootId);
    if not IsWholesaleV5 then
      AssignMaterial(Context, RunId, BatchId, 'VALVES', Catalog.Choose(German, 'Messing', 'Brass'), CategoryId);
    CategoryId := NewCategory(RunId, BatchId, 'FILTERS', 'TECH', Catalog.Choose(German, 'Filtertechnik', 'Filters'), RootId);
    if not IsWholesaleV5 then
      AssignMaterial(Context, RunId, BatchId, 'FILTERS', Catalog.Choose(German, 'Edelstahl', 'Stainless steel'), CategoryId);
    CategoryId := NewCategory(RunId, BatchId, 'SEALS', 'TECH', Catalog.Choose(German, 'Dichtungstechnik', 'Seals'), RootId);
    if not IsWholesaleV5 then
      AssignMaterial(Context, RunId, BatchId, 'SEALS', 'EPDM', CategoryId);
  end;

  local procedure CreateDrugstoreCategories(RunId: Guid; BatchId: Guid; German: Boolean)
  var
    Drugstore: Codeunit "BCSF Drugstore Catalog";
    Group: Text;
    RootId: Guid;
  begin
    RootId := NewCategory(RunId, BatchId, Drugstore.RootCode(), '', Drugstore.GroupCaption(Drugstore.RootCode(), German), RootId);
    foreach Group in Drugstore.GroupCodes().Split(',') do
      NewCategory(RunId, BatchId, CopyStr(Group, 1, 10), Drugstore.RootCode(), Drugstore.GroupCaption(CopyStr(Group, 1, 10), German), RootId);
  end;

  local procedure CreateConsultingCategories(RunId: Guid; BatchId: Guid; German: Boolean)
  var
    Consulting: Codeunit "BCSF Consulting Catalog";
    Group: Text;
    RootId: Guid;
  begin
    RootId := NewCategory(RunId, BatchId, Consulting.RootCode(), '', Consulting.GroupCaption(Consulting.RootCode(), German), RootId);
    foreach Group in Consulting.GroupCodes().Split(',') do
      NewCategory(RunId, BatchId, CopyStr(Group, 1, 10), Consulting.RootCode(), Consulting.GroupCaption(CopyStr(Group, 1, 10), German), RootId);
  end;

  local procedure CreateConstructionCategories(RunId: Guid; BatchId: Guid; German: Boolean)
  var
    Construction: Codeunit "BCSF Construction Catalog";
    Group: Text;
    RootId: Guid;
  begin
    RootId := NewCategory(RunId, BatchId, Construction.RootCode(), '', Construction.GroupCaption(Construction.RootCode(), German), RootId);
    foreach Group in Construction.GroupCodes().Split(',') do
      NewCategory(RunId, BatchId, CopyStr(Group, 1, 10), Construction.RootCode(), Construction.GroupCaption(CopyStr(Group, 1, 10), German), RootId);
  end;

  local procedure CreateServiceCategories(RunId: Guid; BatchId: Guid; German: Boolean)
  var
    ServicePackage: Codeunit "BCSF Service Catalog";
    Group: Text;
    RootId: Guid;
  begin
    RootId := NewCategory(RunId, BatchId, ServicePackage.RootCode(), '', ServicePackage.GroupCaption(ServicePackage.RootCode(), German), RootId);
    foreach Group in ServicePackage.GroupCodes().Split(',') do
      NewCategory(RunId, BatchId, CopyStr(Group, 1, 10), ServicePackage.RootCode(), ServicePackage.GroupCaption(CopyStr(Group, 1, 10), German), RootId);
  end;

  local procedure CreateDistributionCategories(RunId: Guid; BatchId: Guid; German: Boolean)
  var
    DistributionPackage: Codeunit "BCSF Distribution Catalog";
    Group: Text;
    RootId: Guid;
  begin
    RootId := NewCategory(RunId, BatchId, DistributionPackage.RootCode(), '', DistributionPackage.GroupCaption(DistributionPackage.RootCode(), German), RootId);
    foreach Group in DistributionPackage.GroupCodes().Split(',') do
      NewCategory(RunId, BatchId, CopyStr(Group, 1, 10), DistributionPackage.RootCode(), DistributionPackage.GroupCaption(CopyStr(Group, 1, 10), German), RootId);
  end;

  local procedure CreateManufacturingCategories(RunId: Guid; BatchId: Guid; German: Boolean)
  var
    ManufacturingPackage: Codeunit "BCSF Manufacturing Catalog";
    Group: Text;
    RootId: Guid;
  begin
    RootId := NewCategory(RunId, BatchId, ManufacturingPackage.RootCode(), '', ManufacturingPackage.GroupCaption(ManufacturingPackage.RootCode(), German), RootId);
    foreach Group in ManufacturingPackage.GroupCodes().Split(',') do
      NewCategory(RunId, BatchId, CopyStr(Group, 1, 10), ManufacturingPackage.RootCode(), ManufacturingPackage.GroupCaption(CopyStr(Group, 1, 10), German), RootId);
  end;

  local procedure NewCategory(RunId: Guid; BatchId: Guid; Suffix: Code[10]; ParentSuffix: Code[10]; Description: Text; ParentId: Guid): Guid
  var
    Category: Record "Item Category";
    Catalog: Codeunit "BCSF Item Catalog";
    Registry: Codeunit "BCSF Record Registry";
  begin
    Category.Init();
    Category.Validate(Code, Catalog.CategoryCode(RunId, Suffix));
    if ParentSuffix <> '' then
      Category.Validate("Parent Category", Catalog.CategoryCode(RunId, ParentSuffix));
    Category.Validate(Description, CopyStr(Description, 1, MaxStrLen(Category.Description)));
    // Insert, rather than upsert: a colliding foreign category is never adopted.
    Category.Insert(true);
    exit(Registry.RegisterResult(RunId, 'ITEM', 1, 'CAT-' + Suffix, BatchId, Category.RecordId(), ParentId));
  end;

  local procedure AssignMaterial(Context: JsonObject; RunId: Guid; BatchId: Guid; Suffix: Code[10]; Material: Text; ParentId: Guid)
  var
    Contract: Codeunit "BCSF Contract JSON";
    Catalog: Codeunit "BCSF Item Catalog";
  begin
    Assign(Context, RunId, BatchId, 1, Database::"Item Category", Catalog.CategoryCode(RunId, Suffix),
      Catalog.Choose(Contract.GetInteger(Context, 'dataLanguage') = 1, 'Material', 'Material'), Material, 'MAP-' + Suffix, ParentId);
  end;

  procedure Assign(Context: JsonObject; RunId: Guid; BatchId: Guid; LogicalKey: Integer; TableId: Integer; No: Code[20]; AttributeName: Text; Value: Text; Role: Code[30]; ParentId: Guid)
  var
    Attribute: Record "Item Attribute";
    AttributeValue: Record "Item Attribute Value";
    Mapping: Record "Item Attribute Value Mapping";
    Registry: Codeunit "BCSF Record Registry";
    AttributeId: Guid;
  begin
    Attribute.LockTable();
    Attribute.SetRange(Name, AttributeName);
    if not Attribute.FindFirst() then begin
      Attribute.Init();
      Attribute.Validate(Name, CopyStr(AttributeName, 1, MaxStrLen(Attribute.Name)));
      Attribute.Type := Attribute.Type::Text;
      Attribute.Insert(true);
      AttributeId := Registry.RegisterResult(RunId, 'ITEM', LogicalKey, CopyStr(Role + '-ATTR', 1, 30), BatchId, Attribute.RecordId(), ParentId);
    end;
    Attribute.TestField(Blocked, false);
    if Attribute.Type <> Attribute.Type::Option then
      Attribute.TestField(Type, Attribute.Type::Text);
    AttributeValue.LockTable();
    AttributeValue.SetRange("Attribute ID", Attribute.ID);
    AttributeValue.SetRange(Value, Value);
    if not AttributeValue.FindFirst() then begin
      AttributeValue.Init();
      AttributeValue.Validate("Attribute ID", Attribute.ID);
      AttributeValue.Validate(Value, CopyStr(Value, 1, MaxStrLen(AttributeValue.Value)));
      AttributeValue.Insert(true);
      Registry.RegisterResult(RunId, 'ITEM', LogicalKey, CopyStr(Role + '-VALUE', 1, 30), BatchId, AttributeValue.RecordId(), AttributeId);
    end;
    AttributeValue.TestField(Blocked, false);
    Mapping.Init();
    Mapping.Validate("Table ID", TableId);
    Mapping.Validate("No.", No);
    Mapping.Validate("Item Attribute ID", Attribute.ID);
    Mapping.Validate("Item Attribute Value ID", AttributeValue.ID);
    Mapping.Insert(true);
    Registry.RegisterResult(RunId, 'ITEM', LogicalKey, Role, BatchId, Mapping.RecordId(), ParentId);
  end;

  procedure RegisterInherited(RunId: Guid; BatchId: Guid; LogicalKey: Integer; Item: Record Item; ParentId: Guid)
  var
    Mapping: Record "Item Attribute Value Mapping";
    Registry: Codeunit "BCSF Record Registry";
  begin
    Mapping.SetRange("Table ID", Database::Item);
    Mapping.SetRange("No.", Item."No.");
    if Mapping.FindSet() then
      repeat
        Registry.RegisterResult(RunId, 'ITEM', LogicalKey, 'INHERIT-' + Format(Mapping."Item Attribute ID", 0, 9), BatchId, Mapping.RecordId(), ParentId);
      until Mapping.Next() = 0;
  end;

  procedure ValidateCategories(Context: JsonObject; RunId: Guid)
  var
    Category: Record "Item Category";
    Entry: Record "BCSF Generated Record";
    Catalog: Codeunit "BCSF Item Catalog";
    Drugstore: Codeunit "BCSF Drugstore Catalog";
    Consulting: Codeunit "BCSF Consulting Catalog";
    Construction: Codeunit "BCSF Construction Catalog";
    ServicePackage: Codeunit "BCSF Service Catalog";
    DistributionPackage: Codeunit "BCSF Distribution Catalog";
    ManufacturingPackage: Codeunit "BCSF Manufacturing Catalog";
    Contract: Codeunit "BCSF Contract JSON";
    Group: Text;
    Suffix: Code[10];
    Index: Integer;
  begin
    if ManufacturingPackage.Supports(Contract.GetText(Context, 'profileCode'), Contract.GetText(Context, 'profileVersion')) then begin
      Entry.Get(RunId, 'ITEM', 1, 'CAT-' + ManufacturingPackage.RootCode());
      Category.GetBySystemId(Entry."Record SystemId");
      Category.TestField(Code, Catalog.CategoryCode(RunId, ManufacturingPackage.RootCode()));
      Category.TestField("Parent Category", '');
      foreach Group in ManufacturingPackage.GroupCodes().Split(',') do begin
        Entry.Get(RunId, 'ITEM', 1, 'CAT-' + Group);
        Category.GetBySystemId(Entry."Record SystemId");
        Category.TestField(Code, Catalog.CategoryCode(RunId, CopyStr(Group, 1, 10)));
        Category.TestField("Parent Category", Catalog.CategoryCode(RunId, ManufacturingPackage.RootCode()));
      end;
      exit;
    end;
    if DistributionPackage.Supports(Contract.GetText(Context, 'profileCode'), Contract.GetText(Context, 'profileVersion')) then begin
      Entry.Get(RunId, 'ITEM', 1, 'CAT-' + DistributionPackage.RootCode());
      Category.GetBySystemId(Entry."Record SystemId");
      Category.TestField(Code, Catalog.CategoryCode(RunId, DistributionPackage.RootCode()));
      Category.TestField("Parent Category", '');
      foreach Group in DistributionPackage.GroupCodes().Split(',') do begin
        Entry.Get(RunId, 'ITEM', 1, 'CAT-' + Group);
        Category.GetBySystemId(Entry."Record SystemId");
        Category.TestField(Code, Catalog.CategoryCode(RunId, CopyStr(Group, 1, 10)));
        Category.TestField("Parent Category", Catalog.CategoryCode(RunId, DistributionPackage.RootCode()));
      end;
      exit;
    end;
    if ServicePackage.Supports(Contract.GetText(Context, 'profileCode'), Contract.GetText(Context, 'profileVersion')) then begin
      Entry.Get(RunId, 'ITEM', 1, 'CAT-' + ServicePackage.RootCode());
      Category.GetBySystemId(Entry."Record SystemId");
      Category.TestField(Code, Catalog.CategoryCode(RunId, ServicePackage.RootCode()));
      Category.TestField("Parent Category", '');
      foreach Group in ServicePackage.GroupCodes().Split(',') do begin
        Entry.Get(RunId, 'ITEM', 1, 'CAT-' + Group);
        Category.GetBySystemId(Entry."Record SystemId");
        Category.TestField(Code, Catalog.CategoryCode(RunId, CopyStr(Group, 1, 10)));
        Category.TestField("Parent Category", Catalog.CategoryCode(RunId, ServicePackage.RootCode()));
      end;
      exit;
    end;
    if Construction.Supports(Contract.GetText(Context, 'profileCode'), Contract.GetText(Context, 'profileVersion')) then begin
      Entry.Get(RunId, 'ITEM', 1, 'CAT-' + Construction.RootCode());
      Category.GetBySystemId(Entry."Record SystemId");
      Category.TestField(Code, Catalog.CategoryCode(RunId, Construction.RootCode()));
      Category.TestField("Parent Category", '');
      foreach Group in Construction.GroupCodes().Split(',') do begin
        Entry.Get(RunId, 'ITEM', 1, 'CAT-' + Group);
        Category.GetBySystemId(Entry."Record SystemId");
        Category.TestField(Code, Catalog.CategoryCode(RunId, CopyStr(Group, 1, 10)));
        Category.TestField("Parent Category", Catalog.CategoryCode(RunId, Construction.RootCode()));
      end;
      exit;
    end;
    if Consulting.Supports(Contract.GetText(Context, 'profileCode'), Contract.GetText(Context, 'profileVersion')) then begin
      Entry.Get(RunId, 'ITEM', 1, 'CAT-' + Consulting.RootCode());
      Category.GetBySystemId(Entry."Record SystemId");
      Category.TestField(Code, Catalog.CategoryCode(RunId, Consulting.RootCode()));
      Category.TestField("Parent Category", '');
      foreach Group in Consulting.GroupCodes().Split(',') do begin
        Entry.Get(RunId, 'ITEM', 1, 'CAT-' + Group);
        Category.GetBySystemId(Entry."Record SystemId");
        Category.TestField(Code, Catalog.CategoryCode(RunId, CopyStr(Group, 1, 10)));
        Category.TestField("Parent Category", Catalog.CategoryCode(RunId, Consulting.RootCode()));
      end;
      exit;
    end;
    if Drugstore.Supports(Contract.GetText(Context, 'profileCode'), Contract.GetText(Context, 'profileVersion')) then begin
      Entry.Get(RunId, 'ITEM', 1, 'CAT-' + Drugstore.RootCode());
      Category.GetBySystemId(Entry."Record SystemId");
      Category.TestField(Code, Catalog.CategoryCode(RunId, Drugstore.RootCode()));
      Category.TestField("Parent Category", '');
      foreach Group in Drugstore.GroupCodes().Split(',') do begin
        Entry.Get(RunId, 'ITEM', 1, 'CAT-' + Group);
        Category.GetBySystemId(Entry."Record SystemId");
        Category.TestField(Code, Catalog.CategoryCode(RunId, CopyStr(Group, 1, 10)));
        Category.TestField("Parent Category", Catalog.CategoryCode(RunId, Drugstore.RootCode()));
      end;
      exit;
    end;
    for Index := 1 to 5 do begin
      Suffix := CopyStr(SelectStr(Index, 'TECH,FITTINGS,VALVES,FILTERS,SEALS'), 1, 10);
      Entry.Get(RunId, 'ITEM', 1, 'CAT-' + Suffix);
      Category.GetBySystemId(Entry."Record SystemId");
      Category.TestField(Code, Catalog.CategoryCode(RunId, Suffix));
      if Index = 1 then
        Category.TestField("Parent Category", '')
      else
        Category.TestField("Parent Category", Catalog.CategoryCode(RunId, 'TECH'));
    end;
  end;

  procedure CheckAttribute(Item: Record Item; AttributeName: Text; ExpectedValue: Text)
  var
    Attribute: Record "Item Attribute";
    AttributeValue: Record "Item Attribute Value";
    Mapping: Record "Item Attribute Value Mapping";
  begin
    Attribute.SetRange(Name, AttributeName);
    Attribute.FindFirst();
    Attribute.TestField(Blocked, false);
    Mapping.Get(Database::Item, Item."No.", Attribute.ID);
    AttributeValue.Get(Attribute.ID, Mapping."Item Attribute Value ID");
    AttributeValue.TestField(Value, ExpectedValue);
    AttributeValue.TestField(Blocked, false);
  end;
}
