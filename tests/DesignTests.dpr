{ What the IDE of Arti Studio makes of the package. It is given the .dpk. }
program DesignTests;

{$APPTYPE CONSOLE}

uses
  SysUtils, Classes, TypInfo, Vcl.Forms, Ide.Components, Ide.Icons, Ide.Packages, Ide.Designer,
  DesignIntf, DesignEditors, TAPartsEditor, TAChartAxis, TAGraph, TASeries,
  TATools, TATransformations, TAChartReg;

var
  Failed: Integer;

procedure Check(const Name: string; Good: Boolean);
begin
  if Good then
    WriteLn('ok   ', Name)
  else
  begin
    WriteLn('FAIL ', Name);
    Inc(Failed);
  end;
end;

procedure TestPackage(const FileName: string);
var
  List: TPackageList;
  Item: TPackage;
  I: Integer;
begin
  List := TPackageList.Create;
  try
    Item := List.Add(FileName);
    Check('no error: ' + Item.Error, Item.Error = '');
    { The package manager brings this one. }
    Check('missing: ' + Item.Missing.CommaText, Item.Missing.CommaText = 'LclCompat');
    Check('unit with Register: ' + Item.RegisterUnits.CommaText,
      SameText(Item.RegisterUnits.CommaText, 'TAChartReg'));
    Check('pictures', Item.Icons.Count = 1);
    for I := 0 to Item.Icons.Count - 1 do
      LoadIcons(Item.Icons[I]);
  finally
    List.Free;
  end;
end;

procedure TestPalette;
var
  I, Count: Integer;
begin
  RegisterUnit('TAChartReg', Register);
  Check('no errors: ' + RegisterErrors, RegisterErrors = '');
  Count := 0;
  for I := 0 to High(PaletteItems) do
    if PaletteItems[I].Page = 'Chart' then
    begin
      Inc(Count);
      if FindIcon(PaletteItems[I].ComponentClass.ClassName) = nil then
        Check('picture of ' + PaletteItems[I].ComponentClass.ClassName, False);
    end;
  Check('components: ' + IntToStr(Count), Count = 15);
  Check('unit of TChart', SameText(UnitOfClass(TChart), 'TAGraph'));
  Check('unit of a series', SameText(UnitOfClass(TLineSeries), 'TASeries'));
end;

{ The window for the series, and the names of the axes in the Object Inspector }
procedure TestParts(Designer: TFormDesigner);
var
  Chart: TChart;
  Editor: IComponentEditor;
  Parts: TPartsForm;
  Link: IDesigner;
  Line: TLineSeries;
  Found: IDesignerSelections;
  Prop: IProperty;
  Text: string;
  Forms: Integer;
begin
  Chart := TChart(Designer.AddComponent(TChart, Designer.Form, Bounds(300, 300, 200, 150)));
  Link := Designer.Link;
  Editor := GetComponentEditor(Chart, Link);
  Check('editor of a chart', (Editor <> nil) and (Editor.GetVerbCount = 1));
  Check('command of a chart: ' + Editor.GetVerb(0), Editor.GetVerb(0) = 'Edit series...');
  Forms := Screen.FormCount;
  Editor.Edit;
  Check('a window opens', Screen.FormCount = Forms + 1);
  Parts := ShowParts(Chart, nil, Link);
  Line := TLineSeries(Parts.AddPart(TLineSeries));
  Parts.AddPart(TBarSeries);
  Check('series of the chart', Chart.SeriesCount = 2);
  Check('name of a series: ' + Line.Name, Line.Name = Chart.Name + 'LineSeries1');
  Check('a new series is selected', Designer.IsSelected(Chart.Series[1]));
  Parts.List.ItemIndex := 0;
  Check('chosen in the window', Parts.ChosenPart = Line);
  Text := Designer.Text;
  Check('the form file has the series', Pos('object ' + Line.Name + ': TLineSeries', Text) > 0);
  Found := CreateSelectionList;
  Found.Add(Line);
  Prop := CreatePropertyEditor(FindPropertyEditor(Line, GetPropInfo(Line, 'AxisIndexY')),
    GetPropInfo(Line, 'AxisIndexY'), Found, Link);
  Check('no axis: ' + Prop.GetValue, Prop.GetValue = '-1 None');
  Prop.SetValue('0 Left');
  Check('an axis: ' + Prop.GetValue, (Prop.GetValue = '0 Left') and (Line.AxisIndexY = 0));
  Prop := nil;
  Parts.DeletePart;
  Check('a series was deleted', (Chart.SeriesCount = 1) and (Parts.List.Items.Count = 1));
  Designer.Undo;
  Application.ProcessMessages;
  Check('the window closes with the form', Screen.FormCount = Forms);
end;

{ All components on a form, and the form file read again }
procedure TestDesigner;
var
  Form: TForm;
  Designer: TFormDesigner;
  Problems: TStringList;
  I: Integer;
  Text: string;
begin
  Form := TForm.CreateNew(nil);
  Problems := TStringList.Create;
  try
    Form.SetBounds(0, 0, 900, 700);
    Designer := TFormDesigner.Create(Form);
    Designer.Parent := Form;
    Designer.SetBounds(0, 0, 900, 700);
    Designer.LoadText('object Form1: TForm1' + LineEnding + '  ClientHeight = 600' + LineEnding +
      '  ClientWidth = 800' + LineEnding + 'end' + LineEnding, Problems);
    Form.Show;
    for I := 0 to High(PaletteItems) do
      if PaletteItems[I].Page = 'Chart' then
        Designer.AddComponent(PaletteItems[I].ComponentClass, Designer.Form,
          Bounds(8, 8 + 30 * (I mod 17), 200, 100));
    Text := Designer.Text;
    Designer.LoadText(Text, Problems);
    Check('no problems: ' + Problems.Text, Problems.Count = 0);
    Check('the same form file', Designer.Text = Text);
    TestParts(Designer);
  finally
    Problems.Free;
    Form.Free;
  end;
end;

begin
  Application.Initialize;
  TestPackage(ParamStr(1));
  TestPalette;
  TestDesigner;
  if Failed > 0 then
  begin
    WriteLn(Failed, ' failed');
    Halt(1);
  end;
  WriteLn('All tests of the package for the IDE passed');
end.
