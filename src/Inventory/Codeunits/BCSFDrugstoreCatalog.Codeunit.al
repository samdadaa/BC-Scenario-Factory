namespace BCScenarioFactory.Inventory;

using BCScenarioFactory.Core;

/// <summary>
/// Own item assortment of the drugstore package (profile ECOMMERCE, version 1). The assortment is independent of the wholesale
/// catalog: other families, brands, product lines and attributes. Identity of an item = family x brand x size x product line
/// (28 x 12 x 4 x 4 = 5,376 distinct products). Colors, scents and similar choices are BC item variants (created by the item
/// relations), not separate items. The layout is deterministic and independent of batches and run ids.
/// </summary>
codeunit 90493 "BCSF Drugstore Catalog"
{
  Access = Internal;

  procedure Supports(Profile: Text; Version: Text): Boolean
  begin
    exit((Profile = 'ECOMMERCE') and (Version = '1'));
  end;

  procedure Capacity(): Integer
  begin
    exit(5376);
  end;

  /// <summary>Category suffixes below the root category: one per product group.</summary>
  procedure GroupCodes(): Text
  begin
    exit('BODY,COSMETIC,HOUSEHOLD,HEALTH,BABY,PET,PAPER');
  end;

  procedure RootCode(): Code[10]
  begin
    exit('DRUG');
  end;

  procedure GroupCaption(Code: Code[10]; German: Boolean): Text
  begin
    case Code of
      'DRUG': exit(Choose(German, 'Drogerie', 'Drugstore'));
      'BODY': exit(Choose(German, 'Körperpflege', 'Body care'));
      'COSMETIC': exit(Choose(German, 'Kosmetik', 'Cosmetics'));
      'HOUSEHOLD': exit(Choose(German, 'Reinigung und Haushalt', 'Cleaning and household'));
      'HEALTH': exit(Choose(German, 'Gesundheit und Zahnpflege', 'Health and dental care'));
      'BABY': exit(Choose(German, 'Baby', 'Baby'));
      'PET': exit(Choose(German, 'Tierpflege', 'Pet care'));
      'PAPER': exit(Choose(German, 'Papier und Hygiene', 'Paper and hygiene'));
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
    BrandIndex: Integer;
    SizeIndex: Integer;
    LineIndex: Integer;
    Group: Code[10];
    FamilyName: Text;
    Unit: Text;
    Sizes: Text;
    Content: Text;
    Brand: Text;
    Line: Text;
    BaseCost: Decimal;
    Cost: Decimal;
    PackQuantity: Integer;
  begin
    if (LogicalKey < 1) or (LogicalKey > Capacity()) then
      Error(CapacityErr, Capacity(), LogicalKey);
    German := Contract.GetInteger(Context, 'dataLanguage') = 1;
    Family := ((LogicalKey - 1) mod 28) + 1;
    BrandIndex := (((LogicalKey - 1) div 28) mod 12) + 1;
    SizeIndex := (((LogicalKey - 1) div 336) mod 4) + 1;
    LineIndex := (((LogicalKey - 1) div 1344) mod 4) + 1;
    FamilyData(Family, German, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
    Brand := SelectStr(BrandIndex, 'Lunara,Pureva,Fresko,Nordlicht,Vitalis,Dermia,Clario,Bellora,Zenta,Alvina,Brisa,Softis');
    if German then
      Line := SelectStr(LineIndex, 'Classic,Sensitiv,Pflege,Premium')
    else
      Line := SelectStr(LineIndex, 'Classic,Sensitive,Care,Premium');
    Content := SelectStr(SizeIndex, Sizes) + ' ' + Unit;
    Cost := BaseCost;
    case SizeIndex of
      2: Cost := BaseCost * 1.4;
      3: Cost := BaseCost * 1.8;
      4: Cost := BaseCost * 2.4;
    end;
    case LineIndex of
      2: Cost := Cost * 1.1;
      3: Cost := Cost * 1.2;
      4: Cost := Cost * 1.5;
    end;
    Cost := Round(Cost * (90 + (BrandIndex mod 4) * 10) / 100, 0.01);
    Result.Add('description', Brand + ' ' + FamilyName + ' ' + Line + ' ' + Content);
    Result.Add('family', Family);
    Result.Add('category', Group);
    // Food-like families (sweets, pet food) are taxed with the reduced rate; all other drugstore articles with the regular rate.
    if Family in [16, 21, 24] then
      Result.Add('vatRate', 7)
    else
      Result.Add('vatRate', 19);
    Result.Add('cost', Cost);
    Result.Add('price', Round(Cost * (145 + (Family mod 4) * 8) / 100, 0.01));
    Result.Add('packQuantity', PackQuantity);
    Result.Add('reorderPoint', PackQuantity * (1 + (Family mod 3)));
    AddAttribute(Attributes, Choose(German, 'Marke', 'Brand'), Brand, 'BRAND');
    AddAttribute(Attributes, Choose(German, 'Produktlinie', 'Product line'), Line, 'LINE');
    AddAttribute(Attributes, Choose(German, 'Inhalt', 'Content'), Content, 'CONTENT');
    Result.Add('attributes', Attributes);
    exit(Result);
  end;

  /// <summary>Item variant codes of the item (empty: none). Colors, scents and flavors are variants of one item.</summary>
  procedure VariantCodes(LogicalKey: Integer): Text
  var
    Family: Integer;
  begin
    Family := ((LogicalKey - 1) mod 28) + 1;
    if Family in [1, 2, 3, 4, 9, 10, 11, 19, 20, 22] then
      exit('LAV,ZIT');
    if Family in [5, 6, 7, 8] then
      exit('NUDE,BERRY');
    if Family in [21, 24] then
      exit('CHICKEN,SALMON');
    if Family in [13, 16] then
      exit('MINT,HONEY');
    exit('');
  end;

  procedure VariantCaption(VariantCode: Code[10]; German: Boolean): Text
  begin
    case VariantCode of
      'LAV': exit(Choose(German, 'Lavendel', 'Lavender'));
      'ZIT': exit(Choose(German, 'Zitrone', 'Lemon'));
      'NUDE': exit('Nude');
      'BERRY': exit(Choose(German, 'Beere', 'Berry'));
      'CHICKEN': exit(Choose(German, 'Huhn', 'Chicken'));
      'SALMON': exit(Choose(German, 'Lachs', 'Salmon'));
      'MINT': exit(Choose(German, 'Minze', 'Mint'));
      'HONEY': exit(Choose(German, 'Honig', 'Honey'));
    end;
    exit(VariantCode);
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

  local procedure FamilyData(Family: Integer; German: Boolean; var Group: Code[10]; var FamilyName: Text; var Unit: Text; var Sizes: Text; var BaseCost: Decimal; var PackQuantity: Integer)
  begin
    case Family of
      1: Define(German, 'BODY', 'Duschgel', 'Shower gel', 'ml', '150,250,300,400', 95, 12, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
      2: Define(German, 'BODY', 'Shampoo', 'Shampoo', 'ml', '200,250,300,500', 110, 12, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
      3: Define(German, 'BODY', 'Haarspülung', 'Conditioner', 'ml', '200,250,300,400', 105, 12, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
      4: Define(German, 'BODY', 'Handseife', 'Hand soap', 'ml', '250,300,500,1000', 80, 12, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
      5: Define(German, 'COSMETIC', 'Gesichtscreme', 'Face cream', 'ml', '30,50,75,100', 240, 6, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
      6: Define(German, 'COSMETIC', 'Lippenpflege', 'Lip balm', 'g', '4,5,8,10', 90, 24, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
      7: Define(German, 'COSMETIC', 'Make-up Foundation', 'Foundation', 'ml', '20,30,35,40', 320, 6, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
      8: Define(German, 'COSMETIC', 'Nagellack', 'Nail polish', 'ml', '5,8,10,12', 130, 12, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
      9: Define(German, 'HOUSEHOLD', 'Spülmittel', 'Dishwashing liquid', 'ml', '500,750,1000,1500', 85, 12, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
      10: Define(German, 'HOUSEHOLD', 'Flüssigwaschmittel', 'Liquid laundry detergent', 'ml', '1000,1500,2000,3000', 260, 6, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
      11: Define(German, 'HOUSEHOLD', 'Allzweckreiniger', 'All-purpose cleaner', 'ml', '500,750,1000,1500', 90, 12, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
      12: Define(German, 'HOUSEHOLD', 'Müllbeutel', 'Trash bags', 'Stk', '10,20,35,50', 70, 24, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
      13: Define(German, 'HEALTH', 'Vitamin-C-Tabletten', 'Vitamin C tablets', 'Stk', '30,60,90,120', 220, 12, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
      14: Define(German, 'HEALTH', 'Pflaster', 'Plasters', 'Stk', '10,20,40,100', 85, 24, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
      15: Define(German, 'HEALTH', 'Zahnpasta', 'Toothpaste', 'ml', '50,75,100,125', 60, 24, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
      16: Define(German, 'HEALTH', 'Halsbonbons', 'Throat lozenges', 'g', '40,75,100,150', 95, 24, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
      17: Define(German, 'BABY', 'Windeln', 'Diapers', 'Stk', '24,36,48,72', 340, 4, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
      18: Define(German, 'BABY', 'Feuchttücher', 'Baby wipes', 'Stk', '48,56,64,80', 80, 12, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
      19: Define(German, 'BABY', 'Babycreme', 'Baby cream', 'ml', '50,75,100,150', 150, 12, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
      20: Define(German, 'BABY', 'Babybad', 'Baby bath', 'ml', '200,300,400,500', 140, 12, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
      21: Define(German, 'PET', 'Tiersnack', 'Pet treats', 'g', '50,100,150,200', 75, 24, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
      22: Define(German, 'PET', 'Tierpflegeshampoo', 'Pet shampoo', 'ml', '200,250,300,500', 160, 12, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
      23: Define(German, 'PET', 'Katzenstreu', 'Cat litter', 'kg', '2,5,10,15', 350, 4, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
      24: Define(German, 'PET', 'Kauknochen', 'Chew bones', 'Stk', '3,5,8,12', 120, 24, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
      25: Define(German, 'PAPER', 'Taschentücher', 'Tissues', 'Stk', '40,80,100,150', 55, 24, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
      26: Define(German, 'PAPER', 'Toilettenpapier', 'Toilet paper', 'Rollen', '8,10,16,24', 190, 6, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
      27: Define(German, 'PAPER', 'Küchenrolle', 'Kitchen roll', 'Rollen', '2,4,6,8', 130, 12, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
      28: Define(German, 'PAPER', 'Servietten', 'Napkins', 'Stk', '20,40,50,100', 65, 24, Group, FamilyName, Unit, Sizes, BaseCost, PackQuantity);
    end;
  end;

  local procedure Define(German: Boolean; NewGroup: Code[10]; GermanName: Text; EnglishName: Text; NewUnit: Text; NewSizes: Text; CostCents: Integer; NewPack: Integer; var Group: Code[10]; var FamilyName: Text; var Unit: Text; var Sizes: Text; var BaseCost: Decimal; var PackQuantity: Integer)
  begin
    Group := NewGroup;
    FamilyName := Choose(German, GermanName, EnglishName);
    Unit := NewUnit;
    if not German then
      case NewUnit of
        'Stk':
          Unit := 'pcs';
        'Rollen':
          Unit := 'rolls';
      end;
    Sizes := NewSizes;
    BaseCost := CostCents / 100;
    PackQuantity := NewPack;
  end;

  local procedure Choose(German: Boolean; GermanValue: Text; EnglishValue: Text): Text
  begin
    if German then
      exit(GermanValue);
    exit(EnglishValue);
  end;

  var
    CapacityErr: Label 'The drugstore assortment supports up to %1 unique products. Requested item key %2 is out of range.', Comment = '%1 = capacity, %2 = logical item key';
}
