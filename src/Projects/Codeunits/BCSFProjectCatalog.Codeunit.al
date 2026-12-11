namespace BCScenarioFactory.Projects;

/// <summary>
/// Synthetic company projects per industry package. A definition is "name|phase|phase|phase"; a phase is
/// "name~role~task~task~task". Roles: 1 management, 2 IT, 3 purchasing, 4 logistics, 5 sales, 6 marketing,
/// 7 finance, 8 human resources. This is generated business data in the data language, not user interface text.
/// </summary>
codeunit 90496 "BCSF Project Catalog"
{
  Access = Internal;

  procedure ProjectsPerIndustry(): Integer
  begin
    exit(8);
  end;

  procedure TeamSize(): Integer
  begin
    exit(8);
  end;

  /// <summary>
  /// Life cycle per project: 1 running, 2 critical, 3 completed profitable, 4 planning, 5 completed with loss,
  /// 6 needs attention, 7 quote, 8 internal. The small package already contains a healthy and a critical project.
  /// </summary>
  procedure Scenario(LogicalKey: Integer): Integer
  begin
    exit(1 + ((LogicalKey - 1) mod ProjectsPerIndustry()));
  end;

  /// <summary>Target progress in percent: 100 is finished, 0 is not started yet.</summary>
  procedure Progress(Scenario: Integer): Integer
  begin
    exit(Pick(Scenario, '60,90,100,0,100,80,0,45'));
  end;

  /// <summary>Actual hours in percent of the planned hours of the finished work.</summary>
  procedure UsagePercent(Scenario: Integer): Integer
  begin
    exit(Pick(Scenario, '95,140,92,0,145,125,0,100'));
  end;

  /// <summary>Resource sales price in percent of the unit cost. Below 100 is a negative planned margin; 0 is not billable.</summary>
  procedure PricePercent(Scenario: Integer): Integer
  begin
    exit(Pick(Scenario, '180,95,190,170,110,125,175,0'));
  end;

  /// <summary>Share of the finished billable work that is invoiced.</summary>
  procedure InvoicedPercent(Scenario: Integer): Integer
  begin
    exit(Pick(Scenario, '50,30,100,0,100,0,0,0'));
  end;

  /// <summary>Planned hours per working day and work package; overlapping projects create the high and over utilisation.</summary>
  procedure DailyHours(Scenario: Integer): Integer
  begin
    exit(Pick(Scenario, '4,7,4,3,4,6,3,2'));
  end;

  /// <summary>Only projects with physical goods get material and project purchases; software or consulting projects never do.</summary>
  procedure HasMaterial(ProfileCode: Text; Scenario: Integer): Boolean
  begin
    // A consultancy delivers services only: no material and no project purchase of stock items.
    if ProfileCode = 'CONSULTING' then
      exit(false);
    // Construction sites consume building materials; only the internal project (8) is without material.
    if ProfileCode = 'CONSTRUCTION' then
      exit(Scenario in [1, 2, 3, 4, 5, 6, 7]);
    // Service and maintenance calls consume spare parts; only the internal project (8) is without material.
    if ProfileCode = 'SERVICE' then
      exit(Scenario in [1, 2, 3, 4, 5, 6, 7]);
    if ProfileCode = 'ECOMMERCE' then
      exit(Scenario in [2, 4, 5, 7]);
    exit(Scenario in [1, 8]);
  end;

  procedure LeadRole(LogicalKey: Integer): Integer
  begin
    exit(Pick(1 + ((LogicalKey - 1) mod TeamSize()), '1,2,4,7,3,5,6,8'));
  end;

  /// <summary>Capacity per working day: full time, 30 hours (marketing) and 20 hours (finance) per week.</summary>
  procedure CapacityHours(Role: Integer): Decimal
  begin
    exit(Pick(Role, '8,8,8,8,8,6,4,8'));
  end;

  local procedure Pick(Index: Integer; Values: Text) Value: Integer
  begin
    Evaluate(Value, SelectStr(Index, Values));
  end;

  procedure PersonName(Role: Integer): Text[100]
  begin
    exit(CopyStr(SelectStr(Role, 'Julia Brandt,Mehmet Arslan,Sabine Krüger,Tobias Wagner,Nadine Hoffmann,Lukas Becker,Claudia Neumann,Daniel Schulz'), 1, 100));
  end;

  procedure RoleName(Role: Integer; German: Boolean): Text[30]
  begin
    if German then
      exit(CopyStr(SelectStr(Role, 'Projektleitung,IT,Einkauf,Logistik,Vertrieb,Marketing,Finanzen,Personal'), 1, 30));
    exit(CopyStr(SelectStr(Role, 'Project management,IT,Purchasing,Logistics,Sales,Marketing,Finance,Human resources'), 1, 30));
  end;

  procedure Definition(ProfileCode: Text; Index: Integer; German: Boolean): Text
  begin
    if ProfileCode = 'SERVICE' then begin
      if German then
        exit(ServiceGerman(Index));
      exit(ServiceEnglish(Index));
    end;
    if ProfileCode = 'CONSTRUCTION' then begin
      if German then
        exit(ConstructionGerman(Index));
      exit(ConstructionEnglish(Index));
    end;
    if ProfileCode = 'CONSULTING' then begin
      if German then
        exit(ConsultingGerman(Index));
      exit(ConsultingEnglish(Index));
    end;
    if ProfileCode = 'ECOMMERCE' then begin
      if German then
        exit(RetailGerman(Index));
      exit(RetailEnglish(Index));
    end;
    if German then
      exit(WholesaleGerman(Index));
    exit(WholesaleEnglish(Index));
  end;

  local procedure WholesaleGerman(Index: Integer): Text
  begin
    case Index of
      1:
        exit('Neubau Lagerhalle|Planung und Genehmigung~1~Bedarfs- und Flächenanalyse~Architektenplanung~Baugenehmigung einholen|Bauausführung~3~Generalunternehmer beauftragen~Rohbau und Dach~Haustechnik und Brandschutz|Inbetriebnahme~4~Regalsysteme montieren~Bestände umlagern~Abnahme und Übergabe');
      2:
        exit('Einführung neue Warenwirtschaftssoftware|Analyse und Auswahl~2~Prozesse aufnehmen~Anbieter vergleichen~Vertrag abschließen|Umsetzung~2~System konfigurieren~Stammdaten migrieren~Schnittstellen entwickeln|Rollout~8~Key-User schulen~Testbetrieb durchführen~Produktivstart und Nachbetreuung');
      3:
        exit('Lieferantenanbindung per EDI|Konzeption~3~Lieferanten priorisieren~Nachrichtenformate festlegen~Budget freigeben|Technische Anbindung~2~EDI-Plattform einrichten~Mapping erstellen~Testnachrichten austauschen|Ausrollen~3~Pilotlieferanten aktivieren~Weitere Lieferanten anbinden~Erfolg messen');
      4:
        exit('Aufbau B2B-Onlineshop|Konzept~5~Zielkunden befragen~Sortiment festlegen~Lastenheft schreiben|Entwicklung~2~Shopsystem aufsetzen~Preislisten anbinden~Zahlungsarten integrieren|Vermarktung~6~Produktdaten pflegen~Kampagne starten~Kunden freischalten');
      5:
        exit('Erneuerung Fuhrpark|Bedarf~4~Fahrleistung auswerten~Fahrzeugprofile definieren~Wirtschaftlichkeit rechnen|Beschaffung~3~Angebote einholen~Leasing verhandeln~Bestellung auslösen|Umstellung~4~Fahrzeuge übernehmen~Fahrer einweisen~Altfahrzeuge zurückgeben');
      6:
        exit('Erschließung neue Vertriebsregion|Marktanalyse~5~Potenzialkunden ermitteln~Wettbewerb analysieren~Umsatzziele festlegen|Aufbau~8~Außendienst einstellen~Logistikroute planen~Konditionen definieren|Markteintritt~6~Einführungsaktion durchführen~Erstkunden besuchen~Ergebnisse bewerten');
      7:
        exit('Zertifizierung ISO 9001|Vorbereitung~1~Ist-Analyse durchführen~Qualitätsziele festlegen~Verantwortliche benennen|Dokumentation~4~Prozesse beschreiben~Arbeitsanweisungen erstellen~Mitarbeitende schulen|Audit~1~Internes Audit~Maßnahmen umsetzen~Zertifizierungsaudit');
      8:
        exit('Photovoltaik auf dem Lagerdach|Machbarkeit~7~Statik prüfen~Verbrauchsprofil erheben~Förderung beantragen|Installation~3~Fachbetrieb beauftragen~Module montieren~Netzanschluss herstellen|Betrieb~7~Abnahme durchführen~Monitoring einrichten~Amortisation auswerten');
    end;
    exit('');
  end;

  local procedure WholesaleEnglish(Index: Integer): Text
  begin
    case Index of
      1:
        exit('New warehouse building|Planning and permits~1~Analyse demand and space~Architect design~Obtain building permit|Construction~3~Commission general contractor~Shell and roof~Building services and fire protection|Commissioning~4~Install racking~Relocate stock~Acceptance and handover');
      2:
        exit('Introduce new ERP software|Analysis and selection~2~Record processes~Compare vendors~Sign contract|Implementation~2~Configure system~Migrate master data~Develop interfaces|Rollout~8~Train key users~Run test operation~Go live and support');
      3:
        exit('Supplier connection via EDI|Concept~3~Prioritise suppliers~Define message formats~Approve budget|Technical connection~2~Set up EDI platform~Create mappings~Exchange test messages|Rollout~3~Activate pilot suppliers~Connect further suppliers~Measure success');
      4:
        exit('Build B2B web shop|Concept~5~Survey target customers~Define assortment~Write requirements|Development~2~Set up shop system~Connect price lists~Integrate payment methods|Marketing~6~Maintain product data~Launch campaign~Enable customers');
      5:
        exit('Vehicle fleet renewal|Demand~4~Evaluate mileage~Define vehicle profiles~Calculate economics|Procurement~3~Request quotes~Negotiate leasing~Place order|Transition~4~Take over vehicles~Instruct drivers~Return old vehicles');
      6:
        exit('Open new sales region|Market analysis~5~Identify prospects~Analyse competitors~Set revenue targets|Build-up~8~Hire field staff~Plan delivery route~Define conditions|Market entry~6~Run launch offer~Visit first customers~Review results');
      7:
        exit('ISO 9001 certification|Preparation~1~Run gap analysis~Define quality goals~Appoint owners|Documentation~4~Describe processes~Write work instructions~Train employees|Audit~1~Internal audit~Implement actions~Certification audit');
      8:
        exit('Solar system on warehouse roof|Feasibility~7~Check structural load~Collect consumption profile~Apply for funding|Installation~3~Commission installer~Mount panels~Connect to grid|Operation~7~Run acceptance~Set up monitoring~Evaluate payback');
    end;
    exit('');
  end;

  // Service and maintenance calls; engagement 8 is the internal project (scenario 8: no revenue).
  local procedure ServiceGerman(Index: Integer): Text
  begin
    case Index of
      1:
        exit('Wartungsvertrag Klimaanlagen Bürokomplex|Bestandsaufnahme~1~Anlagen erfassen~Wartungsintervalle festlegen~Angebot abstimmen|Wartung~4~Filter und Riemen tauschen~Kältemittel prüfen~Wartungsprotokolle erstellen|Abrechnung~7~Leistungen abrechnen~Ersatzteile verbuchen~Folgetermin planen');
      2:
        exit('Störungsbehebung Produktionslinie Lebensmittelwerk|Störungsannahme~5~Störung aufnehmen~Dringlichkeit bewerten~Techniker einplanen|Instandsetzung~4~Fehlerursache eingrenzen~Lager und Pumpe tauschen~Anlage testen|Nachbereitung~1~Servicebericht erstellen~Abnahme einholen~Rechnung stellen');
      3:
        exit('Modernisierung Heizungsanlage Wohnanlage|Analyse~1~Anlage begehen~Verbrauchsdaten auswerten~Konzept erstellen|Umbau~3~Ersatzteile disponieren~Umwälzpumpen tauschen~Regelung anpassen|Inbetriebnahme~4~Anlage einregeln~Betreiber einweisen~Dokumentation übergeben');
      4:
        exit('Jahreswartung Aufzugs- und Lüftungsanlagen|Planung~1~Termine mit Betreiber abstimmen~Prüfpläne bereitstellen~Teams einteilen|Durchführung~4~Anlagen prüfen~Verschleißteile tauschen~Mängel dokumentieren|Abschluss~7~Prüfberichte übergeben~Leistungen abrechnen~Folgeaufträge anbieten');
      5:
        exit('Notdienst Kälteanlage Hotelbetrieb|Alarmierung~5~Notruf entgegennehmen~Techniker entsenden~Ersatzteile bereitstellen|Reparatur~4~Leckage orten~Magnetventil und Sensor tauschen~Kältemittel auffüllen|Dokumentation~7~Einsatz abrechnen~Bericht übergeben~Wartungsplan anpassen');
      6:
        exit('Instandhaltung Hydraulikpressen Metallbetrieb|Zustandsprüfung~2~Anlagen vermessen~Ölanalyse auswerten~Maßnahmen festlegen|Instandsetzung~4~Hydrauliköl wechseln~Dichtungssätze erneuern~Schütze prüfen|Abnahme~1~Probelauf durchführen~Freigabe einholen~Abrechnung vorbereiten');
      7:
        exit('Elektroprüfung und Reparatur Logistikzentrum|Prüfplanung~1~Prüfumfang festlegen~Termine vereinbaren~Techniker einteilen|Prüfung und Reparatur~3~Sicherungsautomaten tauschen~Sensoren ersetzen~Messprotokolle erstellen|Abschluss~7~Mängelliste übergeben~Leistungen abrechnen~Wiederholungsprüfung planen');
      8:
        exit('Einführung mobiler Serviceberichte und Ersatzteillogistik|Konzept~1~Anforderungen sammeln~Prozesse festlegen~Verantwortliche benennen|Aufbau~2~Apps einrichten~Ersatzteillager anbinden~Vorlagen bereitstellen|Betrieb~8~Techniker schulen~Berichtswesen einführen~Nutzung auswerten');
    end;
    exit('');
  end;

  local procedure ServiceEnglish(Index: Integer): Text
  begin
    case Index of
      1:
        exit('Maintenance contract for office complex air conditioning|Survey~1~Record installations~Define maintenance intervals~Agree offer|Maintenance~4~Replace filters and belts~Check refrigerant~Create maintenance logs|Billing~7~Invoice services~Post spare parts~Plan follow-up visit');
      2:
        exit('Fault repair at a food plant production line|Fault intake~5~Record the fault~Assess urgency~Schedule technician|Repair~4~Isolate the root cause~Replace bearing and pump~Test the plant|Follow-up~1~Create service report~Obtain acceptance~Issue invoice');
      3:
        exit('Heating system modernisation for housing estate|Analysis~1~Inspect the system~Evaluate consumption data~Draw up concept|Conversion~3~Schedule spare parts~Replace circulation pumps~Adjust controls|Commissioning~4~Balance the system~Instruct the operator~Hand over documentation');
      4:
        exit('Annual maintenance of lift and ventilation systems|Planning~1~Agree dates with operator~Provide inspection plans~Assign teams|Execution~4~Inspect systems~Replace wear parts~Document defects|Completion~7~Hand over inspection reports~Invoice services~Offer follow-up orders');
      5:
        exit('Emergency call-out for hotel refrigeration plant|Alarm~5~Take the emergency call~Dispatch technician~Prepare spare parts|Repair~4~Locate the leak~Replace solenoid valve and sensor~Refill refrigerant|Documentation~7~Invoice the call-out~Hand over report~Adjust maintenance plan');
      6:
        exit('Maintenance of hydraulic presses at a metalworking plant|Condition check~2~Measure the machines~Evaluate oil analysis~Define measures|Repair~4~Change hydraulic oil~Renew seal kits~Check contactors|Acceptance~1~Carry out test run~Obtain release~Prepare invoicing');
      7:
        exit('Electrical testing and repair at a logistics centre|Test planning~1~Define test scope~Agree dates~Assign technicians|Testing and repair~3~Replace circuit breakers~Replace sensors~Create measurement logs|Completion~7~Hand over defect list~Invoice services~Plan retest');
      8:
        exit('Introduction of mobile service reports and spare-part logistics|Concept~1~Collect requirements~Define processes~Appoint owners|Set-up~2~Set up apps~Connect spare-part warehouse~Provide templates|Operation~8~Train technicians~Introduce reporting~Evaluate usage');
    end;
    exit('');
  end;

  // Construction projects: engagement 8 is the internal project (scenario 8: no revenue).
  local procedure ConstructionGerman(Index: Integer): Text
  begin
    case Index of
      1:
        exit('Neubau Mehrfamilienhaus Gartenstraße|Planung und Genehmigung~1~Entwurfsplanung abstimmen~Statik prüfen~Baugenehmigung einholen|Rohbau~3~Baustoffe disponieren~Fundament und Bodenplatte herstellen~Mauerwerk und Decken errichten|Ausbau~4~Dach eindecken~Installationen verlegen~Innenausbau abnehmen');
      2:
        exit('Sanierung Verwaltungsgebäude Innenstadt|Bestandsaufnahme~1~Gebäudezustand aufnehmen~Schadstoffe untersuchen~Sanierungskonzept erstellen|Entkernung und Rohbau~4~Rückbau durchführen~Tragwerk ertüchtigen~Material beschaffen|Ausbau~3~Dämmung und Fassade~Haustechnik erneuern~Abnahme mit Bauherr');
      3:
        exit('Dachausbau Wohnanlage Lindenhof|Aufmaß und Planung~1~Dachstuhl aufmessen~Ausbauplanung erstellen~Terminplan abstimmen|Ausführung~4~Dämmung und Plattenwerkstoffe liefern~Trockenbau ausführen~Dachfenster einbauen|Fertigstellung~3~Mängel aufnehmen~Restarbeiten erledigen~Schlussrechnung stellen');
      4:
        exit('Gewerbehalle Industriepark Süd|Planung~1~Bedarf mit Mieter klären~Entwurf erstellen~Kosten kalkulieren|Gründung und Stahlbau~3~Bodengutachten auswerten~Fundamente gießen~Stahlkonstruktion montieren|Hülle und Technik~4~Fassade und Dach schließen~Elektro- und Sanitärinstallation~Übergabe vorbereiten');
      5:
        exit('Wärmedämmung Reihenhaussiedlung|Energieberatung~5~Gebäude bewerten~Förderung beantragen~Angebot abstimmen|Ausführung~4~Dämmstoffe anliefern~Fassaden dämmen~Putz und Anstrich ausführen|Abnahme~7~Aufmaß erstellen~Schlussrechnung prüfen~Förderabrechnung einreichen');
      6:
        exit('Erschließung Neubaugebiet Am Mühlbach|Vorbereitung~1~Vermessung abstimmen~Ausschreibung vorbereiten~Genehmigungen sichern|Tiefbau~4~Kanal und Leitungen verlegen~Straßenunterbau herstellen~Bauabschnitte abnehmen|Abschluss~7~Massen abrechnen~Mängelbeseitigung steuern~Übergabe an Gemeinde');
      7:
        exit('Anbau Kindertagesstätte|Angebot und Planung~5~Raumprogramm klären~Kosten ermitteln~Angebot erstellen|Bau~3~Materialbedarf planen~Holzbau errichten~Haustechnik einbauen|Übergabe~1~Abnahmebegehung durchführen~Mängel beseitigen~Betrieb übergeben');
      8:
        exit('Einführung digitale Bauakte und Baustellenlogistik|Konzept~1~Anforderungen sammeln~Prozesse festlegen~Verantwortliche benennen|Aufbau~2~Plattform einrichten~Vorlagen bereitstellen~Schnittstellen anbinden|Betrieb~8~Poliere einweisen~Pflegeprozess einführen~Nutzung auswerten');
    end;
    exit('');
  end;

  local procedure ConstructionEnglish(Index: Integer): Text
  begin
    case Index of
      1:
        exit('New build apartment block Gartenstrasse|Planning and permit~1~Agree design planning~Check structural calculations~Obtain building permit|Shell construction~3~Schedule building materials~Build foundation and base slab~Erect masonry and floors|Finishing~4~Cover the roof~Lay installations~Accept interior finishing');
      2:
        exit('Refurbishment of city centre office building|Survey~1~Record building condition~Test for hazardous substances~Draw up refurbishment concept|Strip-out and shell~4~Carry out demolition~Reinforce load-bearing structure~Procure materials|Finishing~3~Insulation and facade~Renew building services~Handover to client');
      3:
        exit('Loft conversion Lindenhof housing estate|Survey and planning~1~Measure the roof structure~Prepare conversion plan~Agree schedule|Execution~4~Deliver insulation and boards~Carry out drywall work~Install roof windows|Completion~3~Record defects~Complete remaining work~Issue final invoice');
      4:
        exit('Commercial hall Industriepark Sued|Planning~1~Clarify needs with tenant~Prepare design~Calculate costs|Foundation and steel frame~3~Evaluate soil report~Pour foundations~Erect steel structure|Envelope and services~4~Close facade and roof~Electrical and plumbing installation~Prepare handover');
      5:
        exit('Thermal insulation of terraced housing estate|Energy consulting~5~Assess buildings~Apply for subsidy~Agree offer|Execution~4~Deliver insulation materials~Insulate facades~Apply render and paint|Acceptance~7~Take quantities~Check final invoice~Submit subsidy claim');
      6:
        exit('Development of new housing area Am Muehlbach|Preparation~1~Coordinate surveying~Prepare tender~Secure permits|Civil engineering~4~Lay sewers and utility lines~Build road foundation~Accept construction sections|Completion~7~Settle quantities~Manage defect rectification~Hand over to municipality');
      7:
        exit('Extension of a day care centre|Offer and planning~5~Clarify space programme~Determine costs~Prepare offer|Construction~3~Plan material requirements~Erect timber structure~Install building services|Handover~1~Carry out acceptance inspection~Rectify defects~Hand over operation');
      8:
        exit('Introduction of a digital site file and site logistics|Concept~1~Collect requirements~Define processes~Appoint owners|Set-up~2~Set up platform~Provide templates~Connect interfaces|Operation~8~Instruct foremen~Introduce maintenance process~Evaluate usage');
    end;
    exit('');
  end;

  // Client engagements of a consultancy; engagement 8 is the internal project (scenario 8: no revenue).
  local procedure ConsultingGerman(Index: Integer): Text
  begin
    case Index of
      1:
        exit('ERP-Einführung Maschinenbau-Mittelständler|Analyse und Konzept~1~Prozesse aufnehmen~Soll-Konzept erstellen~Projektplan abstimmen|Umsetzung~2~System konfigurieren~Stammdaten migrieren~Schnittstellen entwickeln|Einführung~8~Anwender schulen~Testbetrieb begleiten~Produktivstart unterstützen');
      2:
        exit('Prozessoptimierung Einkauf und Logistik|Ist-Analyse~3~Einkaufsprozesse analysieren~Lieferantenstruktur bewerten~Schwachstellen dokumentieren|Neugestaltung~4~Soll-Prozesse entwerfen~Kennzahlen definieren~Maßnahmen priorisieren|Umsetzung~1~Pilotbereich umstellen~Ergebnisse messen~Rollout planen');
      3:
        exit('Finanzreporting und Controlling-Dashboard|Anforderungen~7~Berichtsbedarf erheben~Kennzahlenkatalog festlegen~Datenquellen prüfen|Entwicklung~2~Datenmodell aufbauen~Berichte erstellen~Berechtigungen einrichten|Übergabe~7~Fachbereich schulen~Abnahme durchführen~Betrieb übergeben');
      4:
        exit('Cloud-Migration Fachanwendungen|Planung~2~Anwendungslandschaft bewerten~Zielarchitektur festlegen~Migrationsplan erstellen|Migration~2~Umgebung aufbauen~Daten übertragen~Funktionstests durchführen|Betrieb~4~Umschaltung begleiten~Hypercare leisten~Altsysteme abschalten');
      5:
        exit('IT-Sicherheitsaudit und Maßnahmenplan|Bestandsaufnahme~2~Systeme inventarisieren~Richtlinien prüfen~Interviews führen|Prüfung~2~Schwachstellen analysieren~Berechtigungen auswerten~Bericht erstellen|Maßnahmen~1~Maßnahmen priorisieren~Umsetzung begleiten~Nachprüfung durchführen');
      6:
        exit('Schulungsprogramm Digitale Kompetenz|Bedarf~8~Zielgruppen befragen~Lernziele festlegen~Curriculum entwerfen|Durchführung~5~Workshops vorbereiten~Schulungen durchführen~Materialien bereitstellen|Auswertung~8~Feedback einholen~Wirkung messen~Folgeangebot erstellen');
      7:
        exit('Datenmigration und Schnittstellen für Handelsgruppe|Vorbereitung~2~Datenbestand analysieren~Mapping festlegen~Testdaten bereitstellen|Migration~2~Migrationsläufe durchführen~Fehler bereinigen~Schnittstellen anbinden|Abnahme~7~Abstimmung mit Fachbereich~Abschlusslauf durchführen~Dokumentation übergeben');
      8:
        exit('Aufbau interne Wissensplattform|Konzept~1~Anforderungen sammeln~Struktur festlegen~Verantwortliche benennen|Aufbau~2~Plattform einrichten~Methodenbibliothek erfassen~Vorlagen bereitstellen|Betrieb~8~Beratende einweisen~Pflegeprozess einführen~Nutzung auswerten');
    end;
    exit('');
  end;

  local procedure ConsultingEnglish(Index: Integer): Text
  begin
    case Index of
      1:
        exit('ERP implementation for a machinery manufacturer|Analysis and concept~1~Record processes~Create target concept~Agree project plan|Implementation~2~Configure system~Migrate master data~Develop interfaces|Rollout~8~Train users~Support test operation~Support go-live');
      2:
        exit('Process optimisation for purchasing and logistics|Current state~3~Analyse purchasing processes~Assess supplier structure~Document weaknesses|Redesign~4~Design target processes~Define key figures~Prioritise measures|Implementation~1~Convert pilot area~Measure results~Plan rollout');
      3:
        exit('Financial reporting and controlling dashboard|Requirements~7~Collect reporting needs~Define key figure catalogue~Check data sources|Development~2~Build data model~Create reports~Set up permissions|Handover~7~Train business unit~Run acceptance~Hand over operation');
      4:
        exit('Cloud migration of business applications|Planning~2~Assess application landscape~Define target architecture~Create migration plan|Migration~2~Build environment~Transfer data~Run functional tests|Operation~4~Support cutover~Provide hypercare~Shut down legacy systems');
      5:
        exit('IT security audit and action plan|Inventory~2~Inventory systems~Review policies~Conduct interviews|Review~2~Analyse vulnerabilities~Evaluate permissions~Write report|Actions~1~Prioritise actions~Support implementation~Perform follow-up review');
      6:
        exit('Digital skills training programme|Needs~8~Survey target groups~Define learning goals~Design curriculum|Delivery~5~Prepare workshops~Run training sessions~Provide materials|Evaluation~8~Collect feedback~Measure impact~Draft follow-up offer');
      7:
        exit('Data migration and interfaces for a trading group|Preparation~2~Analyse data stock~Define mapping~Provide test data|Migration~2~Run migration cycles~Clean up errors~Connect interfaces|Acceptance~7~Reconcile with business unit~Run final cycle~Hand over documentation');
      8:
        exit('Build internal knowledge platform|Concept~1~Collect requirements~Define structure~Appoint owners|Build~2~Set up platform~Capture method library~Provide templates|Operation~8~Instruct consultants~Introduce maintenance process~Evaluate usage');
    end;
    exit('');
  end;

  local procedure RetailGerman(Index: Integer): Text
  begin
    case Index of
      1:
        exit('Relaunch Webshop|Konzept und Design~6~Kundenfeedback auswerten~Neues Design entwerfen~Seitenstruktur festlegen|Entwicklung~2~Shop-Frontend umsetzen~Checkout optimieren~Produktdaten übernehmen|Go-live~6~Funktionstests durchführen~Weiterleitungen für Suchmaschinen~Relaunch-Kampagne');
      2:
        exit('Eröffnung neue Filiale|Standort~1~Standorte bewerten~Mietvertrag verhandeln~Genehmigungen einholen|Ausbau~3~Ladenbau beauftragen~Einrichtung beschaffen~Kasse und Netzwerk installieren|Eröffnung~8~Personal einstellen und schulen~Erstbestückung Ware~Eröffnungsaktion');
      3:
        exit('Kundenbindungsprogramm mit App|Strategie~6~Zielgruppen definieren~Prämienmodell festlegen~Datenschutz prüfen|Entwicklung~2~App entwickeln~Kassenanbindung herstellen~Punktekonto testen|Start~6~Filialpersonal schulen~Werbekampagne~Nutzung auswerten');
      4:
        exit('Automatisierung Versandlager|Analyse~4~Auftragsstruktur auswerten~Fördertechnik planen~Investition freigeben|Umbau~3~Anlage bestellen~Förderstrecke montieren~Lagerverwaltung anbinden|Anlauf~4~Testkommissionierung~Mitarbeitende einweisen~Leistung abnehmen');
      5:
        exit('Einführung Eigenmarke Pflegeprodukte|Entwicklung~3~Hersteller auswählen~Rezepturen abstimmen~Muster prüfen|Gestaltung~6~Markenname und Logo~Verpackung gestalten~Kennzeichnung prüfen|Markteinführung~5~Erstbestellung auslösen~Regalplatzierung planen~Einführungswerbung');
      6:
        exit('Anbindung Online-Marktplatz|Vorbereitung~5~Marktplatz auswählen~Gebühren kalkulieren~Sortiment bestimmen|Integration~2~Schnittstelle einrichten~Artikeldaten übertragen~Bestandsabgleich testen|Betrieb~5~Pilotangebote veröffentlichen~Retourenprozess festlegen~Erlöse auswerten');
      7:
        exit('Umstellung auf nachhaltige Verpackung|Bestandsaufnahme~4~Verbrauch ermitteln~Alternativen bewerten~Ziele festlegen|Beschaffung~3~Lieferanten anfragen~Muster testen~Rahmenvertrag abschließen|Umstellung~4~Packplätze umrüsten~Team schulen~Kunden informieren');
      8:
        exit('Einführung neues Kassensystem|Auswahl~2~Anforderungen sammeln~Anbieter testen~Vertrag abschließen|Einrichtung~2~Artikel und Preise übernehmen~Zahlungsterminals anbinden~Finanzexport prüfen|Rollout~8~Pilotfiliale umstellen~Personal schulen~Alle Filialen umstellen');
    end;
    exit('');
  end;

  local procedure RetailEnglish(Index: Integer): Text
  begin
    case Index of
      1:
        exit('Web shop relaunch|Concept and design~6~Evaluate customer feedback~Draft new design~Define page structure|Development~2~Build shop front end~Optimise checkout~Migrate product data|Go live~6~Run functional tests~Set up search engine redirects~Relaunch campaign');
      2:
        exit('Open new store|Location~1~Assess locations~Negotiate lease~Obtain permits|Fit-out~3~Commission shopfitter~Procure fixtures~Install checkout and network|Opening~8~Hire and train staff~Stock the store~Opening campaign');
      3:
        exit('Loyalty programme with app|Strategy~6~Define target groups~Define reward model~Check data protection|Development~2~Develop app~Connect checkout~Test points account|Launch~6~Train store staff~Advertising campaign~Evaluate usage');
      4:
        exit('Automate fulfilment warehouse|Analysis~4~Evaluate order structure~Plan conveyor system~Approve investment|Conversion~3~Order equipment~Install conveyor line~Connect warehouse system|Ramp-up~4~Test picking~Instruct employees~Accept performance');
      5:
        exit('Launch private label care products|Development~3~Select manufacturer~Agree formulations~Check samples|Design~6~Brand name and logo~Design packaging~Check labelling|Market launch~5~Place first order~Plan shelf placement~Launch advertising');
      6:
        exit('Connect online marketplace|Preparation~5~Select marketplace~Calculate fees~Define assortment|Integration~2~Set up interface~Transfer item data~Test stock synchronisation|Operation~5~Publish pilot offers~Define return process~Evaluate revenue');
      7:
        exit('Switch to sustainable packaging|Assessment~4~Determine consumption~Evaluate alternatives~Set targets|Procurement~3~Request suppliers~Test samples~Sign framework agreement|Changeover~4~Convert packing stations~Train team~Inform customers');
      8:
        exit('Introduce new point of sale system|Selection~2~Collect requirements~Test vendors~Sign contract|Setup~2~Migrate items and prices~Connect payment terminals~Check finance export|Rollout~8~Convert pilot store~Train staff~Convert all stores');
    end;
    exit('');
  end;
}
