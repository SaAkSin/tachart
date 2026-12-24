{ Draws charts without a screen and uses them as a person would. The tests of TAChart itself for
  sources, geometry and formulas, which are in the folder upstream, run too. }
program ChartTests;

{$APPTYPE CONSOLE}

uses
  {$IFDEF UNIX}cwstring,{$ENDIF}
  SysUtils, Classes, Types, Math, FPCUnit, TestRegistry, System.UITypes, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Imaging.pngimage, TAChartUtils, TAGeometry, TADrawUtils, TADrawerCanvas,
  TATypes, TALegend, TACustomSource, TASources, TAGraph, TACustomSeries, TASeries, TAMultiSeries,
  TARadialSeries, TAFuncSeries, TAPolygonSeries, TAExpressionSeries, TATransformations,
  TAIntervalSources, TAStyles, TATools, TADataTools, TAChartLiveView, TAChartExtentLink,
  TALegendPanel, DbTest, SourcesTest, UtilsTest;

type
  TOpenChart = class(TChart);

  TEvents = class
    Clicked, Extents: Integer;
    procedure PointClick(ATool: TChartTool; APoint: TPoint);
    procedure Calculate(const AX: Double; out AY: Double);
    procedure ExtentChanged(ASender: TChart);
  end;

var
  Checks, Failed: Integer;
  Events: TEvents;
  Form: TForm;

procedure Check(Good: Boolean; const Name: string);
begin
  Inc(Checks);
  if Good then Exit;
  Inc(Failed);
  WriteLn('FAILED ', Name);
end;

procedure CheckText(const Got, Wanted, Name: string);
begin
  Check(Got = Wanted, Name + ': got "' + Got + '", wanted "' + Wanted + '"');
end;

procedure CheckNumber(Got, Wanted: Integer; const Name: string);
begin
  CheckText(IntToStr(Got), IntToStr(Wanted), Name);
end;

procedure CheckNear(Got, Wanted, Delta: Double; const Name: string);
begin
  Check(Abs(Got - Wanted) <= Delta, Name + ': got ' + FloatToStr(Got) + ', wanted ' +
    FloatToStr(Wanted));
end;

{ TEvents }

procedure TEvents.PointClick(ATool: TChartTool; APoint: TPoint);
begin
  Clicked := TDataPointClickTool(ATool).PointIndex;
end;

procedure TEvents.Calculate(const AX: Double; out AY: Double);
begin
  AY := 2 * AX;
end;

procedure TEvents.ExtentChanged(ASender: TChart);
begin
  Inc(Extents);
end;

function NewChart: TChart;
begin
  Result := TChart.Create(Form);
  Result.Parent := Form;
  Result.SetBounds(0, 0, 400, 300);
  Result.Color := clWhite;
end;

{ A line from (0, 0) to (10, 10) }
function AddLine(Chart: TChart): TLineSeries;
var
  I: Integer;
begin
  Result := TLineSeries.Create(Form);
  Chart.AddSeries(Result);
  for I := 0 to 10 do
    Result.AddXY(I, I);
end;

{ The scale of the axes is known once the chart is drawn. }
procedure Paint(Chart: TChart);
var
  Bitmap: TBitmap;
begin
  Bitmap := TBitmap.Create;
  try
    Bitmap.SetSize(Chart.Width, Chart.Height);
    Chart.PaintOnCanvas(Bitmap.Canvas, Rect(0, 0, Chart.Width, Chart.Height));
  finally
    Bitmap.Free;
  end;
end;

procedure RunUpstreamTests;
var
  Outcome: TTestResult;
  I: Integer;
  Separator: Char;
begin
  { They read "1,23" as well as "1.23". }
  Separator := DefaultFormatSettings.DecimalSeparator;
  DefaultFormatSettings.DecimalSeparator := ',';
  Outcome := TTestResult.Create;
  try
    GetTestRegistry.Run(Outcome);
    Check(Outcome.RunTests >= 40, 'the tests of TAChart run');
    Inc(Checks, Outcome.RunTests);
    for I := 0 to Outcome.Errors.Count - 1 do
      Check(False, TTestFailure(Outcome.Errors[I]).AsString);
    for I := 0 to Outcome.Failures.Count - 1 do
      Check(False, TTestFailure(Outcome.Failures[I]).AsString);
  finally
    Outcome.Free;
    DefaultFormatSettings.DecimalSeparator := Separator;
  end;
end;

procedure TestExtent;
var
  Chart: TChart;
  Extent: TDoubleRect;
  P: TPoint;
  Back: TDoublePoint;
begin
  Chart := NewChart;
  AddLine(Chart);
  Paint(Chart);
  Extent := Chart.GetFullExtent;
  CheckNear(Extent.b.X, 10, 1E-9, 'the widest X');
  CheckNear(Extent.b.Y, 10, 1E-9, 'the highest Y');
  P := Chart.GraphToImage(DoublePoint(5, 5));
  Back := Chart.ImageToGraph(P);
  CheckNear(Back.X, 5, 0.05, 'X of a pixel');
  CheckNear(Back.Y, 5, 0.05, 'Y of a pixel');
  Check(Chart.GraphToImage(DoublePoint(5, 9)).Y < P.Y, 'larger values are higher');
  Check(PtInRect(Rect(0, 0, 400, 300), P), 'a point is in the chart');
  Chart.Extent.XMax := 20;
  Chart.Extent.UseXMax := True;
  Paint(Chart);
  Check(Chart.GraphToImage(DoublePoint(5, 5)).X < P.X, 'an extent that is wider');
  Chart.Free;
  CheckNumber(Form.ComponentCount, 0, 'a chart frees its series');
end;

procedure TestSources;
var
  Chart: TChart;
  Line: TLineSeries;
  Source: TListChartSource;
begin
  Chart := NewChart;
  Line := AddLine(Chart);
  Source := TListChartSource.Create(Form);
  Source.DataPoints.Text := '1|10|?|one' + LineEnding + '2|30|$0000FF|two';
  Line.Source := Source;
  CheckNumber(Line.Count, 2, 'points of a source');
  CheckText(Line.Source[1]^.Text, 'two', 'text of a point');
  Paint(Chart);
  CheckNear(Chart.GetFullExtent.b.Y, 30, 1E-9, 'extent of a source');
  Source.Add(3, 50);
  Paint(Chart);
  CheckNear(Chart.GetFullExtent.b.Y, 50, 1E-9, 'extent after a point was added');
  Source.Free;
  Check(Line.Source <> nil, 'a source that is gone');
  Chart.Free;
end;

{ All kinds of series are drawn in every way. An exception would end the program. }
procedure TestAllSeries;
var
  Chart: TChart;
  Series: TBasicChartSeries;
  I, J: Integer;
begin
  for I := 0 to SeriesClassRegistry.Count - 1 do
  begin
    Chart := NewChart;
    Chart.Legend.Visible := True;
    Chart.Title.Visible := True;
    Chart.Title.Text.Text := 'Title';
    Series := TSeriesClass(SeriesClassRegistry.GetClass(I)).Create(Form);
    Chart.AddSeries(Series);
    if Series is TChartSeries then
    begin
      TChartSeries(Series).ListSource.YCount := Max(5, TChartSeries(Series).ListSource.YCount);
      for J := 1 to 6 do
        TChartSeries(Series).AddXY(J, J, [J + 1, J + 2, J + 3, J + 4], 'Point ' + IntToStr(J));
      TChartSeries(Series).Marks.Style := smsLabelValue;
    end;
    try
      Paint(Chart);
      if Series is TChartSeries then
        TChartSeries(Series).Transparency := 100;
      Chart.Depth := 10;
      if Series is TChartSeries then
        TChartSeries(Series).Depth := 10;
      Chart.LeftAxis.Marks.LabelFont.Orientation := 450;
      Paint(Chart);
      Inc(Checks);
    except
      on E: Exception do
        Check(False, 'drawing ' + Series.ClassName + ': ' + E.Message);
    end;
    Chart.Free;
  end;
end;

{ Rectangles are the one thing that bitmaps can draw without a screen. }
procedure TestTransparency;
var
  Bitmap: TBitmap;
  Drawer: IChartDrawer;
  Color: TColor;
begin
  Bitmap := TBitmap.Create;
  try
    Bitmap.SetSize(40, 40);
    Bitmap.Canvas.Brush.Color := clRed;
    Bitmap.Canvas.FillRect(Rect(0, 0, 40, 40));
    Drawer := TCanvasDrawer.Create(Bitmap.Canvas);
    Drawer.DrawingBegin(Rect(0, 0, 40, 40));
    Drawer.SetTransparency(128);
    Drawer.SetBrushParams(bsSolid, clBlue);
    Drawer.FillRect(10, 10, 30, 30);
    { The next part with the same transparency lies above it. }
    Drawer.SetTransparency(128);
    Drawer.SetBrushParams(bsSolid, clLime);
    Drawer.FillRect(10, 10, 15, 30);
    Drawer.SetTransparency(0);
    Drawer.SetBrushParams(bsSolid, clBlue);
    Drawer.FillRect(34, 34, 38, 38);
    Drawer.DrawingEnd;
    Drawer := nil;
    Color := ColorToRGB(Bitmap.Canvas.Pixels[20, 20]);
    CheckNear(Color and $FF, 128, 3, 'red below a transparent rectangle');
    CheckNear(Color shr 16 and $FF, 128, 3, 'blue of a transparent rectangle');
    Color := ColorToRGB(Bitmap.Canvas.Pixels[12, 20]);
    CheckNear(Color shr 8 and $FF, 128, 3, 'green of a second transparent rectangle');
    CheckNear(Color shr 16 and $FF, 64, 3, 'blue below it');
    CheckNumber(ColorToRGB(Bitmap.Canvas.Pixels[5, 5]), clRed, 'beside it');
    CheckNumber(ColorToRGB(Bitmap.Canvas.Pixels[36, 36]), clBlue, 'after it');
  finally
    Bitmap.Free;
  end;
end;

type
  TOpenPie = class(TPieSeries);

  { A series that writes down when it is drawn }
  TOrderSeries = class(TLineSeries)
  public
    procedure Draw(ADrawer: IChartDrawer); override;
  end;

var
  DrawOrder: string;

procedure TOrderSeries.Draw(ADrawer: IChartDrawer);
begin
  DrawOrder := DrawOrder + Title;
  inherited Draw(ADrawer);
end;

{ Of series with the same ZPosition, the later one lies above. The items of one series stand in
  the legend in their order. }
procedure TestOrder;
var
  Chart: TChart;
  Series: TOrderSeries;
  Pie: TPieSeries;
  Items: TChartLegendItems;
  Bitmap: TBitmap;
  I: Integer;
  Names: string;
begin
  Chart := TChart.Create(nil);
  Bitmap := TBitmap.Create;
  Items := TChartLegendItems.Create;
  try
    Bitmap.SetSize(200, 100);
    for I := 1 to 6 do
    begin
      Series := TOrderSeries.Create(Chart);
      Series.Title := IntToStr(I);
      Series.AddXY(0, I);
      Series.AddXY(1, I);
      Chart.AddSeries(Series);
    end;
    DrawOrder := '';
    Chart.PaintOnCanvas(Bitmap.Canvas, Rect(0, 0, 200, 100));
    Check(DrawOrder = '123456', 'series are drawn in their order: ' + DrawOrder);
    TOrderSeries(Chart.Series[1]).ZPosition := 5;
    DrawOrder := '';
    Chart.PaintOnCanvas(Bitmap.Canvas, Rect(0, 0, 200, 100));
    Check(DrawOrder = '134562', 'a higher ZPosition is drawn last: ' + DrawOrder);
    Chart.ClearSeries;
    Pie := TPieSeries.Create(Chart);
    for I := 1 to 6 do
      Pie.AddPie(I, IntToStr(I), clRed);
    Pie.Legend.Multiplicity := lmPoint;
    Pie.Legend.Format := '%2:s';
    Pie.Legend.Order := 3;
    Chart.AddSeries(Pie);
    TOpenPie(Pie).GetLegendItemsBasic(Items);
    Chart.Legend.SortItemsByOrder(Items);
    Names := '';
    for I := 0 to Items.Count - 1 do
      Names := Names + Items[I].Text;
    Check(Names = '123456', 'slices in the legend in their order: ' + Names);
  finally
    Items.Free;
    Bitmap.Free;
    Chart.Free;
  end;
end;

{ What the mouse does without a toolset: the left button zooms, the right one moves. }
procedure TestMouse;
var
  Chart: TChart;
  A, B: TPoint;
begin
  Chart := NewChart;
  AddLine(Chart);
  Chart.OnExtentChanged := Events.ExtentChanged;
  Paint(Chart);
  Events.Extents := 0;
  A := Chart.GraphToImage(DoublePoint(2, 8));
  B := Chart.GraphToImage(DoublePoint(6, 4));
  TOpenChart(Chart).MouseDown(mbLeft, [ssLeft], A.X, A.Y);
  TOpenChart(Chart).MouseMove([ssLeft], B.X, B.Y);
  TOpenChart(Chart).MouseUp(mbLeft, [], B.X, B.Y);
  Paint(Chart);
  Check(Chart.IsZoomed, 'dragging zooms');
  CheckNear(Chart.LogicalExtent.a.X, 2, 0.1, 'left of the zoom');
  CheckNear(Chart.LogicalExtent.b.X, 6, 0.1, 'right of the zoom');
  Check(Events.Extents > 0, 'OnExtentChanged');
  A := Point(200, 150);
  TOpenChart(Chart).MouseDown(mbRight, [ssRight], A.X, A.Y);
  TOpenChart(Chart).MouseMove([ssRight], A.X + 40, A.Y);
  TOpenChart(Chart).MouseUp(mbRight, [], A.X + 40, A.Y);
  Paint(Chart);
  Check(Chart.LogicalExtent.a.X < 1.9, 'the right button moves');
  TOpenChart(Chart).MouseDown(mbLeft, [ssLeft], A.X, A.Y);
  TOpenChart(Chart).MouseUp(mbLeft, [], A.X, A.Y);
  Paint(Chart);
  Check(not Chart.IsZoomed, 'a click shows everything again');
  Chart.Free;
end;

procedure TestTools;
var
  Chart: TChart;
  Tools: TChartToolset;
  Click: TDataPointClickTool;
  Wheel: TZoomMouseWheelTool;
  Hint: TDataPointHintTool;
  Drag: TDataPointDragTool;
  Line: TLineSeries;
  P: TPoint;
  I: Integer;
begin
  Chart := NewChart;
  Line := AddLine(Chart);
  Tools := TChartToolset.Create(Form);
  Chart.Toolset := Tools;
  Click := TDataPointClickTool.Create(Form);
  Click.Toolset := Tools;
  Click.Shift := [ssLeft];
  Click.OnPointClick := Events.PointClick;
  Wheel := TZoomMouseWheelTool.Create(Form);
  Wheel.Toolset := Tools;
  Wheel.ZoomFactor := 2;
  Paint(Chart);
  Events.Clicked := -1;
  P := Chart.GraphToImage(DoublePoint(4, 4));
  TOpenChart(Chart).MouseDown(mbLeft, [ssLeft], P.X, P.Y);
  TOpenChart(Chart).MouseUp(mbLeft, [], P.X, P.Y);
  CheckNumber(Events.Clicked, 4, 'the point that was clicked');
  Check(TOpenChart(Chart).DoMouseWheel([], 120, P), 'the wheel is used');
  Paint(Chart);
  Check(Chart.IsZoomed, 'the wheel zooms');
  Chart.ZoomFull;
  Paint(Chart);
  Hint := TDataPointHintTool.Create(Form);
  Hint.Toolset := Tools;
  Chart.ShowHint := True;
  TOpenChart(Chart).MouseMove([], P.X, P.Y);
  CheckNumber(Hint.PointIndex, 4, 'the point below the mouse');
  Paint(Chart);
  TOpenChart(Chart).MouseMove([], P.X + 60, P.Y);
  Drag := TDataPointDragTool.Create(Form);
  Drag.Toolset := Tools;
  Drag.Shift := [ssShift, ssLeft];
  P := Chart.GraphToImage(DoublePoint(4, 4));
  TOpenChart(Chart).MouseDown(mbLeft, [ssShift, ssLeft], P.X, P.Y);
  TOpenChart(Chart).MouseMove([ssShift, ssLeft], P.X, P.Y - 30);
  TOpenChart(Chart).MouseUp(mbLeft, [ssShift], P.X, P.Y - 30);
  Check(Line.YValue[4] > 4.5, 'a point that was dragged');
  { Every tool with a click, a move and the wheel }
  Chart.Toolset := nil;
  Tools.Free;
  for I := 0 to ToolsClassRegistry.Count - 1 do
  begin
    Tools := TChartToolset.Create(Form);
    Chart.Toolset := Tools;
    with TChartToolClass(ToolsClassRegistry.GetClass(I)).Create(Form) do
    begin
      Toolset := Tools;
      Shift := [ssLeft];
    end;
    try
      TOpenChart(Chart).MouseMove([], P.X, P.Y);
      TOpenChart(Chart).MouseDown(mbLeft, [ssLeft], P.X, P.Y);
      TOpenChart(Chart).MouseMove([ssLeft], P.X + 50, P.Y + 20);
      Paint(Chart);
      TOpenChart(Chart).MouseUp(mbLeft, [], P.X + 50, P.Y + 20);
      TOpenChart(Chart).DoMouseWheel([ssLeft], -120, P);
      Paint(Chart);
      Inc(Checks);
    except
      on E: Exception do
        Check(False, ToolsClassRegistry.GetClass(I).ClassName + ': ' + E.Message);
    end;
    Tools.Free;
  end;
  Chart.Free;
end;

procedure TestTransforms;
var
  Chart: TChart;
  Transforms: TChartAxisTransformations;
  Log: TLogarithmAxisTransform;
  Line: TLineSeries;
  I: Integer;
  Low, Middle, High: Integer;
begin
  Chart := NewChart;
  Line := TLineSeries.Create(Form);
  Chart.AddSeries(Line);
  for I := 0 to 4 do
    Line.AddXY(I, IntPower(10, I));
  Transforms := TChartAxisTransformations.Create(Form);
  Log := TLogarithmAxisTransform.Create(Form);
  Log.Base := 10;
  Log.Transformations := Transforms;
  Chart.LeftAxis.Transformations := Transforms;
  Line.AxisIndexY := Chart.LeftAxis.Index;
  Paint(Chart);
  Low := Chart.YGraphToImage(0);
  Middle := Chart.YGraphToImage(2);
  High := Chart.YGraphToImage(4);
  CheckNear(Low - Middle, Middle - High, 1, 'a logarithmic axis');
  CheckNear(Line.AxisToGraphY(1000), 3, 1E-9, 'the value on it');
  Chart.Free;
  Transforms.Free;
end;

{ To a form file and back }
procedure TestStreaming;
var
  Chart, Copy: TChart;
  Line: TLineSeries;
  Text: TStringStream;
  Binary: TMemoryStream;
  Second: TForm;
begin
  Chart := NewChart;
  Chart.Name := 'Chart1';
  Line := AddLine(Chart);
  Line.Name := 'Line1';
  Line.Title := 'Sales';
  Chart.LeftAxis.Title.Caption := 'Won';
  Chart.LeftAxis.Marks.LabelFont.Orientation := 450;
  Copy := Chart.Clone;
  CheckNumber(Copy.SeriesCount, 1, 'series of a copy');
  CheckText(TLineSeries(Copy.Series[0]).Title, 'Sales', 'the title in a copy');
  Copy.Free;
  Binary := TMemoryStream.Create;
  Text := TStringStream.Create('');
  RegisterClasses([TChart, TLineSeries]);
  Second := TForm.CreateNew(nil);
  try
    Binary.WriteComponent(Form);
    Binary.Position := 0;
    ObjectBinaryToText(Binary, Text);
    Check(Pos('object Line1: TLineSeries', Text.DataString) > 0, 'the series is in the chart');
    Binary.Position := 0;
    Form.Name := '';
    Binary.ReadComponent(Second);
    Copy := Second.FindComponent('Chart1') as TChart;
    CheckNumber(Copy.SeriesCount, 1, 'series after reading');
    CheckText(Copy.LeftAxis.Title.Caption, 'Won', 'title of the axis after reading');
    CheckNumber(Copy.LeftAxis.Marks.LabelFont.Orientation, 450, 'angle after reading');
  finally
    Second.Free;
    Text.Free;
    Binary.Free;
  end;
  Chart.Free;
end;

procedure TestPicture;
var
  Chart: TChart;
  Png: TPngImage;
  Name: string;
begin
  Chart := NewChart;
  AddLine(Chart);
  Name := ExtractFilePath(ParamStr(0)) + 'chart.png';
  Chart.SaveToFile(TPngImage, Name);
  Png := TPngImage.Create;
  try
    Png.LoadFromFile(Name);
    CheckNumber(Png.Width, 400, 'width of the picture');
    CheckNumber(Png.Height, 300, 'height of the picture');
  finally
    Png.Free;
  end;
  Chart.CopyToClipboard;
  Chart.Free;
end;

procedure TestOthers;
var
  Chart, Other: TChart;
  Link: TChartExtentLink;
  Live: TChartLiveView;
  Panel: TChartLegendPanel;
  Func: TFuncSeries;
  Line: TLineSeries;
begin
  Chart := NewChart;
  Other := NewChart;
  AddLine(Chart).Title := 'One';
  AddLine(Other);
  Link := TChartExtentLink.Create(Form);
  Link.LinkedCharts.Add.Chart := Chart;
  Link.LinkedCharts.Add.Chart := Other;
  Link.Enabled := True;
  Paint(Chart);
  Paint(Other);
  Chart.LogicalExtent := DoubleRect(1, 1, 5, 5);
  Paint(Chart);
  Paint(Other);
  CheckNear(Other.LogicalExtent.b.X, 5, 1E-9, 'charts that move together');
  Link.Free;
  Panel := TChartLegendPanel.Create(Form);
  Panel.Parent := Form;
  Panel.Chart := Chart;
  Check(Panel.Chart = Chart, 'a panel with the legend');
  Panel.Free;
  Func := TFuncSeries.Create(Form);
  Func.OnCalculate := Events.Calculate;
  Func.ExtentAutoY := True;
  Func.Extent.XMin := 0;
  Func.Extent.XMax := 10;
  Func.Extent.UseXMin := True;
  Func.Extent.UseXMax := True;
  Chart.AddSeries(Func);
  Chart.ZoomFull;
  Paint(Chart);
  Paint(Chart);
  CheckNear(Chart.LogicalExtent.b.Y, 20, 0.5, 'the extent of a function');
  Func.Free;
  Other.Free;
  Other := NewChart;
  Line := AddLine(Other);
  Live := TChartLiveView.Create(Form);
  Live.Chart := Other;
  Live.ViewportSize := 4;
  Live.Active := True;
  Line.AddXY(20, 20);
  Paint(Other);
  Paint(Other);
  CheckNear(Other.LogicalExtent.b.X, 20, 1, 'the newest points show');
  CheckNear(Other.LogicalExtent.a.X, 16, 1, 'only the newest points show');
  Live.Free;
  Other.Free;
  Chart.Free;
end;

begin
  { As in a program with windows }
  SetExceptionMask([exInvalidOp, exDenormalized, exZeroDivide, exOverflow, exUnderflow,
    exPrecision]);
  Application.Initialize;
  Events := TEvents.Create;
  Form := TForm.CreateNew(nil);
  Form.Show;
  RunUpstreamTests;
  TestExtent;
  TestSources;
  TestAllSeries;
  TestTransparency;
  TestOrder;
  TestMouse;
  TestTools;
  TestTransforms;
  TestStreaming;
  TestPicture;
  TestOthers;
  Form.Free;
  Events.Free;
  WriteLn(Checks, ' checks, ', Failed, ' failed');
  if Failed > 0 then
    Halt(1);
end.
