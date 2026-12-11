namespace BCScenarioFactory.Inventory;

using BCScenarioFactory.Core;

/// <summary>
/// Own logistics-supplies assortment of the distribution and logistics package (profile DISTRIBUTION, version 4). The assortment is independent
/// of the wholesale and drugstore catalogs. Identity of an item = material family x specification x brand
/// (12 x 4 x 3 = 144 distinct stock items). The layout is deterministic and independent of batches and run ids.
/// Versions 1 to 3 of DISTRIBUTION are older technical planning templates that use the generic catalog.
/// </summary>
codeunit 90501 "BCSF Distribution Catalog"
{
  Access = Internal;

  procedure Supports(Profile: Text; Version: Text): Boolean
  begin
    exit((Profile = 'DISTRIBUTION') and (Version = '4'));
  end;

  procedure Capacity(): Integer
  begin
    exit(144);
  end;

  /// <summary>Category suffixes below the root category: one per product group.</summary>
  procedure GroupCodes(): Text
  begin
    exit('PACK,PALLET,SECURE,LABEL');
  end;

  procedure RootCode(): Code[10]
  begin
    exit('LOGI');
  end;

  procedure GroupCaption(Code: Code[10]; German: Boolean): Text
  begin
    case Code of
      'LOGI': exit(Choose(German, 'Logistikbedarf', 'Logistics supplies'));
      'PACK': exit(Choose(German, 'Verpackung', 'Packaging'));
      'PALLET': exit(Choose(German, 'Paletten und Lagertechnik', 'Pallets and storage equipment'));
      'SECURE': exit(Choose(German, 'Ladungssicherung', 'Load securing'));
      'LABEL': exit(Choose(German, 'Kennzeichnung', 'Labelling'));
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
    Brand := SelectStr(BrandIndex, 'Logipack,Palettix,Transcor');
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
        Define(German, 'PACK', 'Versandkarton', 'Shipping carton', 'Bündel 25 Stück', 'Bundle of 25', '300x200x150,400x300x200,600x400x300,800x600x400', '300x200x150,400x300x200,600x400x300,800x600x400', 4500, 25, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      2:
        Define(German, 'PACK', 'Stretchfolie', 'Stretch film', 'Rolle', 'Roll', '17 µm 500 mm,20 µm 500 mm,23 µm 500 mm,17 µm 450 mm', '17 µm 500 mm,20 µm 500 mm,23 µm 500 mm,17 µm 450 mm', 1100, 6, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      3:
        Define(German, 'PACK', 'Paketklebeband', 'Parcel tape', 'Rolle', 'Roll', 'PP 48 mm braun,PP 48 mm transparent,PP 50 mm bedruckt,PVC 48 mm', 'PP 48 mm brown,PP 48 mm clear,PP 50 mm printed,PVC 48 mm', 180, 36, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      4:
        Define(German, 'PACK', 'Luftpolsterfolie', 'Bubble wrap', 'Rolle 100 m', 'Roll 100 m', '300 mm,500 mm,750 mm,1000 mm', '300 mm,500 mm,750 mm,1000 mm', 2200, 4, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      5:
        Define(German, 'PALLET', 'Europalette', 'Euro pallet', 'Stück', 'Piece', 'Standard neu,Standard geprüft,Hygiene neu,Hygiene geprüft', 'Standard new,Standard inspected,Hygiene new,Hygiene inspected', 1250, 20, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      6:
        Define(German, 'PALLET', 'Gitterbox', 'Wire mesh container', 'Stück', 'Piece', 'Halbe Höhe,Volle Höhe,Verzinkt halbe Höhe,Verzinkt volle Höhe', 'Half height,Full height,Galvanised half height,Galvanised full height', 14500, 2, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      7:
        Define(German, 'PALLET', 'Handhubwagen', 'Hand pallet truck', 'Stück', 'Piece', '2000 kg,2500 kg,3000 kg,2500 kg mit Waage', '2000 kg,2500 kg,3000 kg,2500 kg with scale', 21000, 2, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      8:
        Define(German, 'PALLET', 'Weitspannregal', 'Longspan shelving', 'Stück', 'Piece', '1800 mm,2200 mm,2700 mm,3600 mm', '1800 mm,2200 mm,2700 mm,3600 mm', 6800, 4, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      9:
        Define(German, 'SECURE', 'Spanngurt', 'Lashing strap', 'Stück', 'Piece', '25 mm 5 m,35 mm 6 m,50 mm 8 m,50 mm 10 m', '25 mm 5 m,35 mm 6 m,50 mm 8 m,50 mm 10 m', 900, 20, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      10:
        Define(German, 'SECURE', 'Kantenschutz', 'Edge protector', 'Stück', 'Piece', 'Karton 1 m,Karton 1.5 m,Kunststoff 1 m,Kunststoff 2 m', 'Cardboard 1 m,Cardboard 1.5 m,Plastic 1 m,Plastic 2 m', 250, 100, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      11:
        Define(German, 'LABEL', 'Thermoetiketten', 'Thermal labels', 'Rolle', 'Roll', '100x150,100x100,100x50,58x40', '100x150,100x100,100x50,58x40', 650, 12, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
      12:
        Define(German, 'LABEL', 'Etikettendrucker', 'Label printer', 'Stück', 'Piece', '203 dpi USB,203 dpi LAN,300 dpi USB,300 dpi LAN', '203 dpi USB,203 dpi LAN,300 dpi USB,300 dpi LAN', 24500, 2, Group, FamilyName, Content, Specs, BaseCost, PackQuantity);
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
    CapacityErr: Label 'The distribution supplies catalog contains %1 distinct stock items; item number %2 exceeds it. Select a smaller package size.', Comment = '%1 = capacity, %2 = requested item number';
}
