namespace BCScenarioFactory.Inventory;

using BCScenarioFactory.Core;

/// <summary>
/// Own spare-part assortment of the service and maintenance package (profile SERVICE, version 4). The assortment is independent
/// of the wholesale and drugstore catalogs. Identity of an item = material family x specification x brand
/// (12 x 4 x 3 = 144 distinct stock items). The layout is deterministic and independent of batches and run ids.
/// Versions 1 to 3 of SERVICE are older technical planning templates that use the generic catalog.
/// </summary>
codeunit 90500 "BCSF Service Catalog"
{
  Access = Internal;

  procedure Supports(Profile: Text; Version: Text): Boolean
  begin
    exit((Profile = 'SERVICE') and (Version in ['4', '5']));
  end;

  procedure Capacity(): Integer
  begin
    exit(144);
  end;

  /// <summary>Category suffixes below the root category: one per spare-part group.</summary>
  procedure GroupCodes(): Text
  begin
    exit('FILTER,MECH,ELECTRIC,FLUID');
  end;

  procedure RootCode(): Code[10]
  begin
    exit('SPARE');
  end;

  procedure GroupCaption(Code: Code[10]; German: Boolean): Text
  begin
    case Code of
      'SPARE': exit(Choose(German, 'Ersatzteile', 'Spare parts'));
      'FILTER': exit(Choose(German, 'Filter und Dichtungen', 'Filters and seals'));
      'MECH': exit(Choose(German, 'Mechanik und Antriebe', 'Mechanics and drives'));
      'ELECTRIC': exit(Choose(German, 'Elektrik und Sensorik', 'Electrics and sensors'));
      'FLUID': exit(Choose(German, 'Betriebsstoffe und Armaturen', 'Fluids and valves'));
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
    Brand := SelectStr(BrandIndex, 'Servix,Maintra,Kronwerk');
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
    Result.Add('price', Round(Cost * (140 + (Family mod 4) * 5) / 100, 0.01));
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
        Define(German, 'FILTER', 'Luftfilter', 'Air filter', 'Stück', 'Piece', 'G4,F7,F9,M5', 'G4,F7,F9,M5', 1800, 10, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      2:
        Define(German, 'FILTER', 'Ölfilter', 'Oil filter', 'Stück', 'Piece', '60 mm,70 mm,80 mm,90 mm', '60 mm,70 mm,80 mm,90 mm', 1200, 10, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      3:
        Define(German, 'FILTER', 'Dichtungssatz', 'Seal kit', 'Satz', 'Set', 'DN 25,DN 40,DN 50,DN 80', 'DN 25,DN 40,DN 50,DN 80', 2400, 10, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      4:
        Define(German, 'MECH', 'Kugellager', 'Ball bearing', 'Stück', 'Piece', '6204,6205,6206,6208', '6204,6205,6206,6208', 900, 20, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      5:
        Define(German, 'MECH', 'Keilrippenriemen', 'V-ribbed belt', 'Stück', 'Piece', '6PK1200,6PK1500,8PK1700,8PK2000', '6PK1200,6PK1500,8PK1700,8PK2000', 1600, 10, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      6:
        Define(German, 'MECH', 'Umwälzpumpe', 'Circulation pump', 'Stück', 'Piece', '25-40,25-60,32-60,40-80', '25-40,25-60,32-60,40-80', 18500, 2, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      7:
        Define(German, 'ELECTRIC', 'Temperatursensor', 'Temperature sensor', 'Stück', 'Piece', 'PT100,PT1000,NTC 10k,NTC 20k', 'PT100,PT1000,NTC 10k,NTC 20k', 2600, 10, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      8:
        Define(German, 'ELECTRIC', 'Schütz', 'Contactor', 'Stück', 'Piece', '9 A,12 A,18 A,25 A', '9 A,12 A,18 A,25 A', 3200, 5, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      9:
        Define(German, 'ELECTRIC', 'Sicherungsautomat', 'Circuit breaker', 'Stück', 'Piece', 'B10 A,B16 A,C16 A,C25 A', 'B10 A,B16 A,C16 A,C25 A', 700, 20, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      10:
        Define(German, 'FLUID', 'Hydrauliköl', 'Hydraulic oil', 'Kanister 20 l', 'Canister 20 l', 'HLP 32,HLP 46,HLP 68,HVLP 46', 'HLP 32,HLP 46,HLP 68,HVLP 46', 7800, 4, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      11:
        Define(German, 'FLUID', 'Kältemittel', 'Refrigerant', 'Flasche 11 kg', 'Cylinder 11 kg', 'R32,R410A,R134a,R407C', 'R32,R410A,R134a,R407C', 14500, 2, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      12:
        Define(German, 'FLUID', 'Magnetventil', 'Solenoid valve', 'Stück', 'Piece', 'G 1/4,G 3/8,G 1/2,G 3/4', 'G 1/4,G 3/8,G 1/2,G 3/4', 4200, 5, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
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
    CapacityErr: Label 'The service spare-part catalog contains %1 distinct stock items; item number %2 exceeds it. Select a smaller package size.', Comment = '%1 = capacity, %2 = requested item number';
}
