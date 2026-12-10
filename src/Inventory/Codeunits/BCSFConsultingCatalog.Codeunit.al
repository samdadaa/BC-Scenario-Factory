namespace BCScenarioFactory.Inventory;

using BCScenarioFactory.Core;

/// <summary>
/// Own service assortment of the consulting package (profile CONSULTING, version 4). Every article is a BC item of type Service
/// that is billed per hour. Identity of an item = service family x field of expertise x experience level
/// (12 x 6 x 3 = 216 distinct services). The layout is deterministic and independent of batches and run ids.
/// Versions 1 to 3 of CONSULTING are older technical planning templates that use the generic catalog.
/// </summary>
codeunit 90499 "BCSF Consulting Catalog"
{
  Access = Internal;

  procedure Supports(Profile: Text; Version: Text): Boolean
  begin
    exit((Profile = 'CONSULTING') and (Version = '4'));
  end;

  procedure Capacity(): Integer
  begin
    exit(216);
  end;

  /// <summary>Category suffixes below the root category: one per service group.</summary>
  procedure GroupCodes(): Text
  begin
    exit('ADVISORY,PROJECT,IMPLEMENT,TRAINING,SUPPORT');
  end;

  procedure RootCode(): Code[10]
  begin
    exit('CONSULT');
  end;

  procedure GroupCaption(Code: Code[10]; German: Boolean): Text
  begin
    case Code of
      'CONSULT': exit(Choose(German, 'Beratungsleistungen', 'Consulting services'));
      'ADVISORY': exit(Choose(German, 'Fachberatung', 'Advisory'));
      'PROJECT': exit(Choose(German, 'Projektleistungen', 'Project services'));
      'IMPLEMENT': exit(Choose(German, 'Einführung und Technik', 'Implementation and technology'));
      'TRAINING': exit(Choose(German, 'Schulung und Workshops', 'Training and workshops'));
      'SUPPORT': exit(Choose(German, 'Betreuung und Prüfung', 'Support and review'));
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
    DomainIndex: Integer;
    LevelIndex: Integer;
    Group: Code[10];
    FamilyName: Text;
    DomainName: Text;
    LevelName: Text;
    BaseCost: Decimal;
    Cost: Decimal;
    Margin: Integer;
  begin
    if (LogicalKey < 1) or (LogicalKey > Capacity()) then
      Error(CapacityErr, Capacity(), LogicalKey);
    German := Contract.GetInteger(Context, 'dataLanguage') = 1;
    Family := ((LogicalKey - 1) mod 12) + 1;
    DomainIndex := (((LogicalKey - 1) div 12) mod 6) + 1;
    LevelIndex := (((LogicalKey - 1) div 72) mod 3) + 1;
    FamilyData(Family, German, Group, FamilyName, BaseCost);
    DomainName := Choose(German, SelectStr(DomainIndex, 'ERP,Finanzwesen,Logistik,Cloud und Infrastruktur,Datenanalyse,Cybersicherheit'),
      SelectStr(DomainIndex, 'ERP,Finance,Logistics,Cloud and infrastructure,Data analytics,Cyber security'));
    LevelName := SelectStr(LevelIndex, 'Junior,Professional,Senior');
    Cost := BaseCost;
    Margin := 165;
    case LevelIndex of
      2:
        begin
          Cost := BaseCost * 1.35;
          Margin := 170;
        end;
      3:
        begin
          Cost := BaseCost * 1.8;
          Margin := 175;
        end;
    end;
    // Fields of expertise with scarce specialists are more expensive.
    if DomainIndex in [4, 6] then
      Cost := Cost * 1.1;
    Cost := Round(Cost, 0.01);
    Result.Add('description', FamilyName + ' ' + DomainName + ' – ' + LevelName);
    Result.Add('itemType', 'service');
    Result.Add('family', Family);
    Result.Add('category', Group);
    Result.Add('vatRate', 19);
    Result.Add('cost', Cost);
    Result.Add('price', Round(Cost * Margin / 100, 0.01));
    // One pack is a working day of eight hours; services keep it for the shared item contract only.
    Result.Add('packQuantity', 8);
    AddAttribute(Attributes, Choose(German, 'Leistungsart', 'Service type'), FamilyName, 'SERVICE');
    AddAttribute(Attributes, Choose(German, 'Fachgebiet', 'Field of expertise'), DomainName, 'DOMAIN');
    AddAttribute(Attributes, Choose(German, 'Erfahrungsstufe', 'Experience level'), LevelName, 'LEVEL');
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

  local procedure FamilyData(Family: Integer; German: Boolean; var Group: Code[10]; var FamilyName: Text; var BaseCost: Decimal)
  begin
    case Family of
      1: Define(German, 'ADVISORY', 'Strategieberatung', 'Strategy consulting', 95, Group, FamilyName, BaseCost);
      2: Define(German, 'ADVISORY', 'Prozessberatung', 'Process consulting', 85, Group, FamilyName, BaseCost);
      3: Define(German, 'ADVISORY', 'Change-Management', 'Change management', 80, Group, FamilyName, BaseCost);
      4: Define(German, 'PROJECT', 'Projektmanagement', 'Project management', 85, Group, FamilyName, BaseCost);
      5: Define(German, 'PROJECT', 'Projektcontrolling', 'Project controlling', 75, Group, FamilyName, BaseCost);
      6: Define(German, 'IMPLEMENT', 'Systemeinführung', 'System implementation', 90, Group, FamilyName, BaseCost);
      7: Define(German, 'IMPLEMENT', 'Datenmigration', 'Data migration', 80, Group, FamilyName, BaseCost);
      8: Define(German, 'IMPLEMENT', 'Schnittstellenentwicklung', 'Integration development', 95, Group, FamilyName, BaseCost);
      9: Define(German, 'TRAINING', 'Schulung und Workshop', 'Training and workshop', 70, Group, FamilyName, BaseCost);
      10: Define(German, 'SUPPORT', 'Anwendersupport', 'User support', 60, Group, FamilyName, BaseCost);
      11: Define(German, 'SUPPORT', 'Revision und Compliance', 'Audit and compliance', 90, Group, FamilyName, BaseCost);
      12: Define(German, 'SUPPORT', 'Reporting und Analyse', 'Reporting and analytics', 78, Group, FamilyName, BaseCost);
    end;
  end;

  local procedure Define(German: Boolean; NewGroup: Code[10]; GermanName: Text; EnglishName: Text; HourlyCost: Integer; var Group: Code[10]; var FamilyName: Text; var BaseCost: Decimal)
  begin
    Group := NewGroup;
    FamilyName := Choose(German, GermanName, EnglishName);
    BaseCost := HourlyCost;
  end;

  procedure Choose(German: Boolean; GermanValue: Text; EnglishValue: Text): Text
  begin
    if German then
      exit(GermanValue);
    exit(EnglishValue);
  end;

  var
    CapacityErr: Label 'The consulting service catalog contains %1 distinct services; item number %2 exceeds it. Select a smaller package size.', Comment = '%1 = capacity, %2 = requested item number';
}
