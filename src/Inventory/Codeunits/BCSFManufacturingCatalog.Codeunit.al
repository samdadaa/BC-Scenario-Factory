namespace BCScenarioFactory.Inventory;

using BCScenarioFactory.Core;

/// <summary>
/// Own raw-material and bought-in-component assortment of the manufacturing package (profile MANUFACTURING, version 4). The assortment is
/// independent of the wholesale and drugstore catalogs. Identity of an item = material family x specification x brand
/// (12 x 4 x 3 = 144 distinct stock items). The layout is deterministic and independent of batches and run ids.
/// Versions 1 to 3 of MANUFACTURING are older technical planning templates that use the generic catalog.
/// </summary>
codeunit 90503 "BCSF Manufacturing Catalog"
{
  Access = Internal;

  procedure Supports(Profile: Text; Version: Text): Boolean
  begin
    exit((Profile = 'MANUFACTURING') and (Version = '4'));
  end;

  procedure Capacity(): Integer
  begin
    exit(144);
  end;

  /// <summary>Category suffixes below the root category: one per product group.</summary>
  procedure GroupCodes(): Text
  begin
    exit('METAL,PLASTIC,ELECTRIC,FASTEN');
  end;

  procedure RootCode(): Code[10]
  begin
    exit('RAWMAT');
  end;

  procedure GroupCaption(Code: Code[10]; German: Boolean): Text
  begin
    case Code of
      'RAWMAT': exit(Choose(German, 'Rohstoffe und Zukaufteile', 'Raw materials and bought-in parts'));
      'METAL': exit(Choose(German, 'Metall und Halbzeug', 'Metal and semi-finished goods'));
      'PLASTIC': exit(Choose(German, 'Kunststoff und Gummi', 'Plastics and rubber'));
      'ELECTRIC': exit(Choose(German, 'Elektrik und Elektronik', 'Electrics and electronics'));
      'FASTEN': exit(Choose(German, 'Verbindungs- und Antriebselemente', 'Fasteners and drive elements'));
    end;
    exit('');
  end;

  procedure BuildValues(Context: JsonObject; LogicalKey: Integer): JsonObject
  var
    Contract: Codeunit "BCSF Contract JSON";
    Result: JsonObject;
    Attributes: JsonArray;
    German: Boolean;
    Family: Integer;
    SpecIndex: Integer;
    BrandIndex: Integer;
    Group: Code[10];
    FamilyName: Text;
    Content: Text;
    Specs: Text;
    Spec: Text;
    Brand: Text;
    BaseCost: Decimal;
    Cost: Decimal;
    PackQuantity: Integer;
  begin
    if (LogicalKey < 1) or (LogicalKey > Capacity()) then
      Error(CapacityErr, Capacity(), LogicalKey);
    German := Contract.GetInteger(Context, 'dataLanguage') = 1;
    Family := ((LogicalKey - 1) mod 12) + 1;
    SpecIndex := (((LogicalKey - 1) div 12) mod 4) + 1;
    BrandIndex := (((LogicalKey - 1) div 48) mod 3) + 1;
    FamilyData(Family, German, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
    Spec := SelectStr(SpecIndex, Specs);
    Brand := SelectStr(BrandIndex, 'Ferrotec,Kronmetall,Marlen');
    // A higher specification costs more; the premium brand is dearer, the economy brand cheaper.
    Cost := BaseCost * (100 + (SpecIndex - 1) * 18) / 100;
    case BrandIndex of
      1:
        Cost := Cost * 0.92;
      3:
        Cost := Cost * 1.15;
    end;
    Cost := Round(Cost, 0.01);
    Result.Add('description', Brand + ' ' + FamilyName + ' ' + Spec);
    Result.Add('family', Family);
    Result.Add('category', Group);
    Result.Add('vatRate', 19);
    Result.Add('cost', Cost);
    Result.Add('price', Round(Cost * (130 + (Family mod 4) * 5) / 100, 0.01));
    Result.Add('packQuantity', PackQuantity);
    Result.Add('reorderPoint', PackQuantity * (1 + (Family mod 3)));
    AddAttribute(Attributes, Choose(German, 'Marke', 'Brand'), Brand, 'BRAND');
    AddAttribute(Attributes, Choose(German, 'Ausführung', 'Specification'), Spec, 'SPEC');
    AddAttribute(Attributes, Choose(German, 'Gebinde', 'Packaging'), Content, 'CONTENT');
    Result.Add('attributes', Attributes);
    exit(Result);
  end;

  local procedure AddAttribute(var Attributes: JsonArray; AttributeName: Text; Value: Text; Role: Text)
  var
    Entry: JsonObject;
  begin
    Entry.Add('name', AttributeName);
    Entry.Add('value', Value);
    Entry.Add('role', Role);
    Attributes.Add(Entry);
  end;

  local procedure FamilyData(Family: Integer; German: Boolean; var Group: Code[10]; var FamilyName: Text; var Content: Text; var Specs: Text; var BaseCost: Decimal; var PackQuantity: Integer)
  begin
    case Family of
      1:
        Define(German, 'METAL', 'Stahlblech', 'Steel sheet', 'Tafel', 'Sheet', '1,0 mm,1,5 mm,2,0 mm,3,0 mm', '1.0 mm,1.5 mm,2.0 mm,3.0 mm', 3800, 10, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      2:
        Define(German, 'METAL', 'Aluminiumprofil', 'Aluminium profile', 'Stange 3 m', 'Bar 3 m', '20x20,30x30,40x40,40x80', '20x20,30x30,40x40,40x80', 2900, 10, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      3:
        Define(German, 'METAL', 'Edelstahlrohr', 'Stainless steel tube', 'Stange 6 m', 'Bar 6 m', 'DN 15,DN 25,DN 40,DN 50', 'DN 15,DN 25,DN 40,DN 50', 5200, 5, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      4:
        Define(German, 'PLASTIC', 'Kunststoffgranulat', 'Plastic granules', 'Sack 25 kg', 'Bag 25 kg', 'PA6,PP,ABS,POM', 'PA6,PP,ABS,POM', 18000, 4, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      5:
        Define(German, 'PLASTIC', 'Dichtungsprofil', 'Sealing profile', 'Rolle 25 m', 'Roll 25 m', 'EPDM 8 mm,EPDM 12 mm,Silikon 8 mm,Silikon 12 mm', 'EPDM 8 mm,EPDM 12 mm,Silicone 8 mm,Silicone 12 mm', 6500, 8, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      6:
        Define(German, 'PLASTIC', 'Gehäusedeckel', 'Housing cover', 'Stück', 'Piece', 'Typ S,Typ M,Typ L,Typ XL', 'Type S,Type M,Type L,Type XL', 1900, 10, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      7:
        Define(German, 'ELECTRIC', 'Elektromotor', 'Electric motor', 'Stück', 'Piece', '0,25 kW,0,55 kW,1,1 kW,2,2 kW', '0.25 kW,0.55 kW,1.1 kW,2.2 kW', 14500, 2, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      8:
        Define(German, 'ELECTRIC', 'Leiterplatte', 'Circuit board', 'Stück', 'Piece', 'Typ A,Typ B,Typ C,Typ D', 'Type A,Type B,Type C,Type D', 2800, 10, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      9:
        Define(German, 'ELECTRIC', 'Steckverbinder', 'Connector', 'Beutel 50 Stück', 'Bag of 50', '4-polig,8-polig,12-polig,24-polig', '4-pin,8-pin,12-pin,24-pin', 450, 10, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      10:
        Define(German, 'FASTEN', 'Sechskantschraube', 'Hex bolt', 'Karton 500 Stück', 'Box of 500', 'M6,M8,M10,M12', 'M6,M8,M10,M12', 1800, 10, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      11:
        Define(German, 'FASTEN', 'Sicherungsmutter', 'Lock nut', 'Karton 500 Stück', 'Box of 500', 'M6,M8,M10,M12', 'M6,M8,M10,M12', 1200, 10, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      12:
        Define(German, 'FASTEN', 'Zahnrad', 'Gear wheel', 'Stück', 'Piece', 'Z 20,Z 30,Z 40,Z 60', 'Z 20,Z 30,Z 40,Z 60', 2200, 10, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
    end;
  end;

  local procedure Define(German: Boolean; NewGroup: Code[10]; GermanName: Text; EnglishName: Text; GermanContent: Text; EnglishContent: Text; GermanSpecs: Text; EnglishSpecs: Text; CostCents: Integer; NewPack: Integer; var Group: Code[10]; var FamilyName: Text; var Content: Text; var Specs: Text; var BaseCost: Decimal; var PackQuantity: Integer)
  begin
    Group := NewGroup;
    FamilyName := Choose(German, GermanName, EnglishName);
    Content := Choose(German, GermanContent, EnglishContent);
    Specs := Choose(German, GermanSpecs, EnglishSpecs);
    BaseCost := CostCents / 100;
    PackQuantity := NewPack;
  end;

  procedure Choose(German: Boolean; GermanValue: Text; EnglishValue: Text): Text
  begin
    if German then
      exit(GermanValue);
    exit(EnglishValue);
  end;

  var
    CapacityErr: Label 'The manufacturing materials catalog contains %1 distinct stock items; item number %2 exceeds it. Select a smaller package size.', Comment = '%1 = capacity, %2 = requested item number';
}
