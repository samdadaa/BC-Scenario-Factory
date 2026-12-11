namespace BCScenarioFactory.Inventory;

using BCScenarioFactory.Core;

/// <summary>
/// Own building-material assortment of the construction package (profile CONSTRUCTION, version 4). The assortment is independent
/// of the wholesale and drugstore catalogs. Identity of an item = material family x specification x brand
/// (12 x 4 x 3 = 144 distinct stock items). The layout is deterministic and independent of batches and run ids.
/// Versions 1 to 3 of CONSTRUCTION are older technical planning templates that use the generic catalog.
/// </summary>
codeunit 90497 "BCSF Construction Catalog"
{
  Access = Internal;

  procedure Supports(Profile: Text; Version: Text): Boolean
  begin
    exit((Profile = 'CONSTRUCTION') and (Version in ['4', '5']));
  end;

  procedure Capacity(): Integer
  begin
    exit(144);
  end;

  /// <summary>Category suffixes below the root category: one per material group.</summary>
  procedure GroupCodes(): Text
  begin
    exit('STRUCT,TIMBER,INSUL,ELECTRIC,PLUMB,FINISH');
  end;

  procedure RootCode(): Code[10]
  begin
    exit('BUILD');
  end;

  procedure GroupCaption(Code: Code[10]; German: Boolean): Text
  begin
    case Code of
      'BUILD': exit(Choose(German, 'Baustoffe', 'Building materials'));
      'STRUCT': exit(Choose(German, 'Rohbau', 'Structural work'));
      'TIMBER': exit(Choose(German, 'Holz und Plattenwerkstoffe', 'Timber and boards'));
      'INSUL': exit(Choose(German, 'Dämmung und Dach', 'Insulation and roofing'));
      'ELECTRIC': exit(Choose(German, 'Elektroinstallation', 'Electrical installation'));
      'PLUMB': exit(Choose(German, 'Sanitär und Heizung', 'Plumbing and heating'));
      'FINISH': exit(Choose(German, 'Ausbau und Farben', 'Interior finishing and paint'));
    end;
    exit('');
  end;

  procedure BuildValues(Context: JsonObject; LogicalKey: Integer): JsonObject
  var
    Contract: Codeunit "BCSF Contract JSON";
    Lines: Codeunit "BCSF Service Lines Catalog";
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
    // Version 5 appends four service items behind the stock assortment (mixed sales documents).
    if Lines.IsServiceKey(Context, LogicalKey) then
      exit(Lines.BuildValues(Context, LogicalKey));
    if (LogicalKey < 1) or (LogicalKey > Capacity()) then
      Error(CapacityErr, Capacity(), LogicalKey);
    German := Contract.GetInteger(Context, 'dataLanguage') = 1;
    Family := ((LogicalKey - 1) mod 12) + 1;
    SpecIndex := (((LogicalKey - 1) div 12) mod 4) + 1;
    BrandIndex := (((LogicalKey - 1) div 48) mod 3) + 1;
    FamilyData(Family, German, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
    Spec := SelectStr(SpecIndex, Specs);
    Brand := SelectStr(BrandIndex, 'Baufix,Terrano,Kronberg');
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
    Result.Add('price', Round(Cost * (135 + (Family mod 4) * 5) / 100, 0.01));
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
        Define(German, 'STRUCT', 'Portlandzement', 'Portland cement', 'Sack 25 kg', 'Bag 25 kg', 'CEM II 32 R,CEM II 42 N,CEM I 42 R,CEM I 52 N', 'CEM II 32 R,CEM II 42 N,CEM I 42 R,CEM I 52 N', 520, 40, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      2:
        Define(German, 'STRUCT', 'Hochlochziegel', 'Perforated brick', 'Stück', 'Piece', '24 cm,30 cm,36.5 cm,42.5 cm', '24 cm,30 cm,36.5 cm,42.5 cm', 130, 100, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      3:
        Define(German, 'STRUCT', 'Betonstahlmatte', 'Reinforcing mesh', 'Matte', 'Mat', 'Q131,Q188,Q257,Q335', 'Q131,Q188,Q257,Q335', 3800, 10, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      4:
        Define(German, 'TIMBER', 'Konstruktionsvollholz', 'Structural timber', 'Meter', 'Metre', '60x120 mm,60x160 mm,80x160 mm,100x200 mm', '60x120 mm,60x160 mm,80x160 mm,100x200 mm', 580, 20, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      5:
        Define(German, 'TIMBER', 'OSB-Platte', 'OSB board', 'Platte', 'Board', '12 mm,15 mm,18 mm,22 mm', '12 mm,15 mm,18 mm,22 mm', 1100, 20, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      6:
        Define(German, 'INSUL', 'Mineralwolle-Dämmplatte', 'Mineral wool insulation board', 'Paket', 'Pack', '60 mm,100 mm,140 mm,180 mm', '60 mm,100 mm,140 mm,180 mm', 1400, 10, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      7:
        Define(German, 'INSUL', 'Dachziegel', 'Roof tile', 'Stück', 'Piece', 'Ton rot,Ton anthrazit,Beton grau,Beton schwarz', 'Clay red,Clay anthracite,Concrete grey,Concrete black', 85, 200, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      8:
        Define(German, 'ELECTRIC', 'Mantelleitung NYM-J', 'Sheathed cable NYM-J', 'Ring 50 m', 'Reel 50 m', '3x1.5 mm²,3x2.5 mm²,5x1.5 mm²,5x2.5 mm²', '3x1.5 mm²,3x2.5 mm²,5x1.5 mm²,5x2.5 mm²', 3800, 5, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      9:
        Define(German, 'PLUMB', 'Kupferrohr', 'Copper pipe', 'Stange 5 m', 'Bar 5 m', '15 mm,18 mm,22 mm,28 mm', '15 mm,18 mm,22 mm,28 mm', 2200, 10, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      10:
        Define(German, 'PLUMB', 'HT-Abflussrohr', 'HT waste pipe', 'Rohr 2 m', 'Pipe 2 m', 'DN 50,DN 75,DN 100,DN 125', 'DN 50,DN 75,DN 100,DN 125', 450, 20, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      11:
        Define(German, 'FINISH', 'Gipskartonplatte', 'Plasterboard', 'Platte', 'Board', '9.5 mm,12.5 mm,15 mm,18 mm', '9.5 mm,12.5 mm,15 mm,18 mm', 500, 20, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      12:
        Define(German, 'FINISH', 'Fassadenfarbe', 'Facade paint', 'Eimer', 'Bucket', 'Weiß 5 l,Weiß 10 l,Anthrazit 5 l,Anthrazit 10 l', 'White 5 l,White 10 l,Anthracite 5 l,Anthracite 10 l', 2800, 12, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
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
    CapacityErr: Label 'The construction material catalog contains %1 distinct stock items; item number %2 exceeds it. Select a smaller package size.', Comment = '%1 = capacity, %2 = requested item number';
}
