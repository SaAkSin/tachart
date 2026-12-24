{ Puts the components of TAChart in the palette of Arti Studio, and gives them their editors.
  Programs do not use this unit.

  This file is part of the package of TAChart for Arti Studio, and has the same license.
  See COPYING.modifiedLGPL.txt. }
unit TAChartReg;

interface

procedure Register;

implementation

{$R TAChart.dcr}

uses
  SysUtils, Classes, TypInfo, Math, DesignIntf, DesignEditors, TAPartsEditor, TAChartUtils,
  TAChartStrConsts, TAChartAxis, TAGraph, TACustomSeries, TASeries, TAMultiSeries,
  TARadialSeries, TAFuncSeries, TAPolygonSeries, TAExpressionSeries, TASources, TADbSource,
  TAIntervalSources, TATransformations, TAStyles, TATools, TADataTools, TAChartLiveView,
  TAChartExtentLink, TALegendPanel;

type
  TSeriesKind = class(TPartsKind)
  public
    function Title: string; override;
    function Registry: TClassRegistry; override;
    function PartsOf(Owner: TComponent): TFPList; override;
    procedure Add(Owner, Part: TComponent); override;
  end;

  TToolsKind = class(TPartsKind)
  public
    function Title: string; override;
    function Registry: TClassRegistry; override;
    function PartsOf(Owner: TComponent): TFPList; override;
    procedure Add(Owner, Part: TComponent); override;
  end;

  TTransformsKind = class(TPartsKind)
  public
    function Title: string; override;
    function Registry: TClassRegistry; override;
    function PartsOf(Owner: TComponent): TFPList; override;
    procedure Add(Owner, Part: TComponent); override;
  end;

  TPartsKindClass = class of TPartsKind;

  { A double click, and the first command of the popup menu }
  TPartsComponentEditor = class(TComponentEditor)
  public
    procedure ExecuteVerb(Index: Integer); override;
    function GetVerb(Index: Integer): string; override;
    function GetVerbCount: Integer; override;
  end;

  { An axis of the chart, by its number and its name }
  TAxisIndexProperty = class(TIntegerProperty)
  protected
    function Chart: TChart; virtual;
    function IsOffered(Axis: TChartAxis): Boolean; virtual;
  public
    function GetAttributes: TPropertyAttributes; override;
    function GetValue: string; override;
    procedure GetValues(Proc: TGetStrProc); override;
    procedure SetValue(const Value: string); override;
  end;

  TOrthogonalAxisIndexProperty = class(TAxisIndexProperty)
  protected
    function Chart: TChart; override;
    function IsOffered(Axis: TChartAxis): Boolean; override;
  end;

{ The kind of the parts of a component }
function KindOf(Component: TComponent): TPartsKindClass;
begin
  if Component is TChart then
    Result := TSeriesKind
  else if Component is TChartToolset then
    Result := TToolsKind
  else
    Result := TTransformsKind;
end;

{ TSeriesKind }

function TSeriesKind.Title: string;
begin
  Result := sesSeriesEditorTitle;
end;

function TSeriesKind.Registry: TClassRegistry;
begin
  Result := SeriesClassRegistry;
end;

function TSeriesKind.PartsOf(Owner: TComponent): TFPList;
begin
  Result := TChart(Owner).Series.List;
end;

procedure TSeriesKind.Add(Owner, Part: TComponent);
begin
  TChart(Owner).AddSeries(TBasicChartSeries(Part));
end;

{ TToolsKind }

function TToolsKind.Title: string;
begin
  Result := tasToolsEditorTitle;
end;

function TToolsKind.Registry: TClassRegistry;
begin
  Result := ToolsClassRegistry;
end;

function TToolsKind.PartsOf(Owner: TComponent): TFPList;
begin
  Result := TChartToolset(Owner).Tools;
end;

procedure TToolsKind.Add(Owner, Part: TComponent);
begin
  TChartTool(Part).Toolset := TChartToolset(Owner);
end;

{ TTransformsKind }

function TTransformsKind.Title: string;
begin
  Result := tasAxisTransformsEditorTitle;
end;

function TTransformsKind.Registry: TClassRegistry;
begin
  Result := AxisTransformsClassRegistry;
end;

function TTransformsKind.PartsOf(Owner: TComponent): TFPList;
begin
  Result := TChartAxisTransformations(Owner).List;
end;

procedure TTransformsKind.Add(Owner, Part: TComponent);
begin
  TAxisTransform(Part).Transformations := TChartAxisTransformations(Owner);
end;

{ TPartsComponentEditor }

procedure TPartsComponentEditor.ExecuteVerb(Index: Integer);
begin
  ShowParts(Component, KindOf(Component).Create, Designer);
end;

function TPartsComponentEditor.GetVerb(Index: Integer): string;
var
  Kind: TPartsKind;
begin
  Kind := KindOf(Component).Create;
  try
    Result := Kind.Title + '...';
  finally
    Kind.Free;
  end;
end;

function TPartsComponentEditor.GetVerbCount: Integer;
begin
  Result := 1;
end;

{ TAxisIndexProperty }

function TAxisIndexProperty.Chart: TChart;
begin
  Result := (GetComponent(0) as TCustomChartSeries).ParentChart;
end;

function TAxisIndexProperty.IsOffered(Axis: TChartAxis): Boolean;
begin
  Result := True;
end;

function TAxisIndexProperty.GetAttributes: TPropertyAttributes;
begin
  Result := [paMultiSelect, paValueList, paRevertable];
end;

function TAxisIndexProperty.GetValue: string;
var
  Index: Integer;
begin
  Index := GetOrdValue;
  Result := IntToStr(Index) + ' None';
  if (Chart <> nil) and InRange(Index, 0, Chart.AxisList.Count - 1) then
    Result := IntToStr(Index) + ' ' + Chart.AxisList[Index].DisplayName;
end;

procedure TAxisIndexProperty.GetValues(Proc: TGetStrProc);
var
  I: Integer;
begin
  Proc('-1 None');
  if Chart = nil then Exit;
  for I := 0 to Chart.AxisList.Count - 1 do
    if IsOffered(Chart.AxisList[I]) then
      Proc(IntToStr(I) + ' ' + Chart.AxisList[I].DisplayName);
end;

{ A number, with or without the name }
procedure TAxisIndexProperty.SetValue(const Value: string);
var
  Text: string;
begin
  Text := Trim(Value) + ' ';
  inherited SetValue(Copy(Text, 1, Pos(' ', Text) - 1));
end;

{ TOrthogonalAxisIndexProperty }

function TOrthogonalAxisIndexProperty.Chart: TChart;
begin
  Result := (GetComponent(0) as TChartAxis).GetChart as TChart;
end;

function TOrthogonalAxisIndexProperty.IsOffered(Axis: TChartAxis): Boolean;
begin
  Result := Axis.IsVertical <> (GetComponent(0) as TChartAxis).IsVertical;
end;

procedure RegisterParts(Registry: TClassRegistry);
var
  I: Integer;
begin
  for I := 0 to Registry.Count - 1 do
    RegisterNoIcon([TComponentClass(Registry.GetClass(I))]);
end;

procedure Register;
begin
  RegisterComponents(CHART_COMPONENT_IDE_PAGE, [TChart, TListChartSource, TSortedChartSource,
    TRandomChartSource, TUserDefinedChartSource, TCalculatedChartSource, TDbChartSource,
    TIntervalChartSource, TDateTimeIntervalChartSource, TChartToolset,
    TChartAxisTransformations, TChartStyles, TChartLegendPanel, TChartLiveView,
    TChartExtentLink]);
  RegisterParts(SeriesClassRegistry);
  RegisterParts(ToolsClassRegistry);
  RegisterParts(AxisTransformsClassRegistry);
  RegisterComponentEditor(TChart, TPartsComponentEditor);
  RegisterComponentEditor(TChartToolset, TPartsComponentEditor);
  RegisterComponentEditor(TChartAxisTransformations, TPartsComponentEditor);
  RegisterPropertyEditor(TypeInfo(TChartAxisIndex), TCustomChartSeries, '', TAxisIndexProperty);
  RegisterPropertyEditor(TypeInfo(TChartAxisIndex), TChartAxis, '',
    TOrthogonalAxisIndexProperty);
end;

end.
