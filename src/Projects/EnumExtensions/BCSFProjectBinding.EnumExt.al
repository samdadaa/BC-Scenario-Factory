namespace BCScenarioFactory.Projects;

using BCScenarioFactory.ModuleRegistry;

enumextension 90497 "BCSF Project Binding" extends "BCSF Generator Type"
{
  value(90495; CompanyProjects)
  {
    Caption = 'Company Projects';
    Implementation = "BCSF Generator" = "BCSF Project Generator";
  }
}
