{ Draws charts into a PNG file, to look at how the system draws them.
  Usage: ChartPicture picture.png }
program ChartPicture;

uses
  SysUtils, Classes, Types, Math, Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Imaging.pngimage,
  TAChartUtils, TADrawUtils, TADrawerCanvas, TATypes, TALegend, TACustomSource, TAGraph,
  TASeries, TAMultiSeries, TARadialSeries;

const
  ChartWidth = 380;
  ChartHeight = 280;

var
  Form: TForm;
  Picture: TBitmap;
  Count: Integer;

function NewChart(const Title: string): TChart;
begin
  Result := TChart.Create(Form);
  Result.Parent := Form;
  Result.SetBounds(0, 0, ChartWidth, ChartHeight);
  Result.Color := clWhite;
  Result.BackColor := clWhite;
  Result.Title.Text.Text := Title;
  Result.Title.Visible := True;
end;

{ Three beside each other }
procedure Add(Chart: TChart);
var
  R: TRect;
begin
  R := Bounds(Count mod 3 * ChartWidth, Count div 3 * ChartHeight, ChartWidth, ChartHeight);
  Chart.PaintOnCanvas(Picture.Canvas, R);
  Inc(Count);
end;

procedure DrawLines;
var
  Chart: TChart;
  Line: TLineSeries;
  I: Integer;
begin
  Chart := NewChart('선과 점');
  Chart.Legend.Visible := True;
  Chart.LeftAxis.Title.Caption := '세로 축';
  Chart.LeftAxis.Title.Visible := True;
  Line := TLineSeries.Create(Form);
  Line.Title := '곡선';
  Line.SeriesColor := clRed;
  Line.ShowPoints := True;
  Chart.AddSeries(Line);
  for I := 0 to 10 do
    Line.AddXY(I, Sqr(I) / 10);
  Line := TLineSeries.Create(Form);
  Line.Title := '파선';
  Line.SeriesColor := clBlue;
  Line.LinePen.Style := psDash;
  Line.LinePen.Width := 2;
  Line.Marks.Style := smsValue;
  Chart.AddSeries(Line);
  for I := 0 to 10 do
    Line.AddXY(I, 8 - I / 2);
  Add(Chart);
end;

procedure DrawBars;
var
  Chart: TChart;
  Bar: TBarSeries;
  I, J: Integer;
begin
  Chart := NewChart('<b>막대</b>와 <font color="red">무늬</font>');
  Chart.Title.TextFormat := tfHTML;
  for J := 0 to 1 do
  begin
    Bar := TBarSeries.Create(Form);
    Bar.BarBrush.Color := RGB(40 + 160 * J, 120, 200 - 120 * J);
    if J = 0 then
      Bar.BarBrush.Style := bsBDiagonal;
    Bar.BarWidthPercent := 40;
    Bar.BarOffsetPercent := 40 * J - 20;
    Chart.AddSeries(Bar);
    for I := 1 to 5 do
      Bar.AddXY(I, I + 1 + J, '항목 ' + IntToStr(I));
  end;
  Chart.BottomAxis.Marks.Source := Bar.Source;
  Chart.BottomAxis.Marks.Style := smsLabel;
  Chart.BottomAxis.Marks.LabelFont.Orientation := 450;
  Add(Chart);
end;

procedure DrawAreas;
var
  Chart: TChart;
  Area: TAreaSeries;
  I, J: Integer;
begin
  Chart := NewChart('비치는 면');
  for J := 0 to 1 do
  begin
    Area := TAreaSeries.Create(Form);
    if J = 0 then
      Area.AreaBrush.Color := clRed
    else
      Area.AreaBrush.Color := clBlue;
    Area.Transparency := 128;
    Chart.AddSeries(Area);
    for I := 0 to 20 do
      Area.AddXY(I / 2, 5 + 3 * Sin(I / 2 + 2 * J));
  end;
  Add(Chart);
end;

procedure DrawPies;
var
  Chart: TChart;
  Pie: TPieSeries;
  J: Integer;
begin
  for J := 0 to 1 do
  begin
    Chart := NewChart('원');
    Chart.LeftAxis.Visible := False;
    Chart.BottomAxis.Visible := False;
    Pie := TPieSeries.Create(Form);
    Chart.AddSeries(Pie);
    Pie.AddPie(3, '사과', clRed);
    Pie.AddPie(2, '배', clLime);
    Pie.AddPie(5, '귤', clYellow);
    Pie.Marks.Style := smsLabelPercent;
    if J = 1 then
    begin
      Chart.Depth := 20;
      Pie.Depth := 20;
      Pie.RotateLabels := True;
    end;
    Add(Chart);
  end;
end;

procedure DrawCandles;
var
  Chart: TChart;
  Candle: TOpenHighLowCloseSeries;
  I: Integer;
begin
  Chart := NewChart('주가');
  Chart.LeftAxis.Marks.LabelFont.Orientation := 900;
  Candle := TOpenHighLowCloseSeries.Create(Form);
  Candle.Mode := mCandleStick;
  Candle.CandlestickDownBrush.Color := clRed;
  Chart.AddSeries(Candle);
  for I := 1 to 8 do
    Candle.AddXOHLC(I, 5 + Sin(I), 8 + Sin(I), 3 + Cos(I), 5 + Cos(I));
  Add(Chart);
end;

var
  Png: TPngImage;
begin
  Application.Initialize;
  Form := TForm.CreateNew(nil);
  Picture := TBitmap.Create;
  Png := TPngImage.Create;
  try
    Picture.SetSize(3 * ChartWidth, 2 * ChartHeight);
    Picture.Canvas.Brush.Color := clWhite;
    Picture.Canvas.FillRect(Rect(0, 0, Picture.Width, Picture.Height));
    DrawLines;
    DrawBars;
    DrawAreas;
    DrawPies;
    DrawCandles;
    Png.Assign(Picture);
    Png.SaveToFile(ParamStr(1));
  finally
    Png.Free;
    Picture.Free;
    Form.Free;
  end;
end.
