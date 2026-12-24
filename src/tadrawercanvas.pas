{
 *****************************************************************************
  See the file COPYING.modifiedLGPL.txt, included in this distribution,
  for details about the license.
 *****************************************************************************

  Authors: Alexander Klenin

}

unit TADrawerCanvas;

{$MODE ObjFPC}{$H+}{$COPERATORS ON}

{$H+}

interface

uses
  Classes, Types, FPImage, SysUtils, Vcl.Backend, Vcl.Graphics, TAChartUtils, TADrawUtils;

type
  IChartTCanvasDrawer = interface
  ['{6D8E5591-6788-4D2D-9FE6-596D5157C3C2}']
    function GetCanvas: TCanvas;
    property Canvas: TCanvas read GetCanvas;
  end;

  { Draws the same on two bitmaps, one of which began white and the other black. Where they
    differ tells how much of each pixel was covered. That gives a transparent picture without
    asking anything of the bitmaps of the system. }
  TChartLayer = class(TGraphicsContext)
  strict private
    FBitmaps: array [0..1] of TBitmap;
    FBounds: TRect;
    FCanvas: TCanvas;
  public
    constructor Create(const ABounds: TRect);
    destructor Destroy; override;
  public
    procedure SaveState; override;
    procedure RestoreState; override;
    procedure Translate(X, Y: Integer); override;
    procedure ClipRect(const R: TRect); override;
    procedure FillRect(const R: TRect; Color: TColor); override;
    procedure Rectangle(const R: TRect; const Pen: TPenSpec; const Brush: TBrushSpec); override;
    procedure RoundRect(const R: TRect; RX, RY: Integer; const Pen: TPenSpec;
      const Brush: TBrushSpec); override;
    procedure Ellipse(const R: TRect; const Pen: TPenSpec; const Brush: TBrushSpec); override;
    procedure Poly(const Points: Vcl.Backend.TPointArray; Closed: Boolean;
      const Pen: TPenSpec; const Brush: TBrushSpec); override;
    procedure DrawText(const R: TRect; const Text: AnsiString; const Font: TFontSpec;
      Align: TAlignment; WordWrap: Boolean); override;
    procedure DrawCells(X, Y, CellWidth: Integer; const Text: AnsiString;
      const Font: TFontSpec); override;
    procedure DrawBitmap(Bitmap: TBackendBitmap; const Dest, Source: TRect;
      Opacity: Byte); override;
    procedure DrawSteps(const Steps: TPathSteps; const Stroke: TStrokeSpec;
      const Brush: TBrushSpec); override;
    procedure DrawTextAt(X, Baseline: Double; const Text: AnsiString;
      const Font: TFontSpec; Size: Double); override;
    procedure DrawTextUpAt(Baseline, Y: Double; const Text: AnsiString;
      const Font: TFontSpec; Size: Double); override;
  public
    { Puts what was drawn on another canvas }
    procedure DrawOn(ACanvas: TCanvas; AOpacity: Byte);
    property Canvas: TCanvas read FCanvas;
  end;

  { TCanvasDrawer }

  TCanvasDrawer = class(
    TBasicDrawer, IChartDrawer, IChartTCanvasDrawer)
  strict private
    FBounds: TRect;
    FClipping: Boolean;
    FClipRect: TRect;
    FLayer: TChartLayer;
    FOrientation: Integer;
    procedure DrawHatch(const APoints: array of TDoublePoint);
    procedure DrawPath(const APoints: array of TDoublePoint);
    procedure DrawTurnedText(AX, AY: Integer; const AText: String);
    function EffColor(AColor, ADefault: TChartColor): TChartColor;
    procedure ReleaseLayer;
    procedure SetBrush(ABrush: TBrush);
    procedure SetFont(AFont: TFont);
    procedure SetPen(APen: TPen);
  strict protected
    FCanvas: TCanvas;
    FPaintingPattern: Integer;
    FPatternPainter: TChartLinePatternPainter;
    function SimpleTextExtent(const AText: String): TPoint; override;
    procedure SimpleTextOut(AX, AY: Integer; const AText: String); override;
  public
    procedure AddToFontOrientation(ADelta: Integer);
    procedure ClippingStart;
    procedure ClippingStart(const AClipRect: TRect);
    procedure ClippingStop;
    constructor Create(ACanvas: TCanvas);
    destructor Destroy; override;
    procedure DrawingBegin(const ABoundingBox: TRect); override;
    procedure DrawingEnd; override;
    procedure Ellipse(AX1, AY1, AX2, AY2: Integer);
    procedure FillRect(AX1, AY1, AX2, AY2: Integer);
    function GetBrushColor: TChartColor;
    function GetCanvas: TCanvas; virtual;
    function GetFontAngle: Double; override;
    function GetFontColor: TFPColor; override;
    function GetFontName: String; override;
    function GetFontSize: Integer; override;
    function GetFontStyle: TChartFontStyles; override;
    function GetPenColor: TChartColor;
    function GetPenStyle: TPenStyle;
    function GetPenWidth: Integer;
    procedure Line(AX1, AY1, AX2, AY2: Integer);
    procedure Line(const AP1, AP2: TPoint);
    procedure LineTo(AX, AY: Integer); override;
    procedure MoveTo(AX, AY: Integer); override;
    procedure Polygon(
      const APoints: array of TPoint; AStartIndex, ANumPts: Integer); override;
    procedure Polyline(
      const APoints: array of TPoint; AStartIndex, ANumPts: Integer);
    procedure PrepareSimplePen(AColor: TChartColor);
    procedure PutImage(AX, AY: Integer; AImage: TFPCustomImage); override;
    procedure PutPixel(AX, AY: Integer; AColor: TChartColor); override;
    procedure RadialPie(
      AX1, AY1, AX2, AY2: Integer;
      AStartAngle16Deg, AAngleLength16Deg: Integer);
    procedure Rectangle(const ARect: TRect);
    procedure Rectangle(AX1, AY1, AX2, AY2: Integer);
    procedure ResetFont;
    procedure SetAntialiasingMode(AValue: TChartAntialiasingMode);
    procedure SetBrushColor(AColor: TChartColor);
    procedure SetBrushParams(AStyle: TBrushStyle; AColor: TChartColor);
    procedure SetEnhancedBrokenLines(AValue: Boolean); override;
    procedure SetPenColor(AColor: TChartColor);
    procedure SetPenParams(AStyle: TPenStyle; AColor: TChartColor; AWidth: Integer = 1);
    procedure SetPenStyle(AStyle: TPenStyle);
    procedure SetPenWidth(AWidth: Integer);
    procedure SetTransparency(ATransparency: TChartTransparency);
  end;

  TScaledCanvasDrawer = class(TCanvasDrawer)
  protected
    FCoeff: Double;
  public
    constructor Create(ACanvas: TCanvas; ACoeff: Double; AScaleItems: TScaleItems);
    function Scale(ADistance: Integer): Integer; override;
  end;

  function CanvasGetFontOrientationFunc(AFont: TFont): Integer;
  function ChartColorSysToFPColor(AChartColor: TChartColor): TFPColor;


implementation

uses
  Math, LCLType, LCLIntf, TAGeometry;

const
  { A layer needs eight bytes a pixel. Larger drawings, as on paper, get paler colors instead. }
  MAX_LAYER_SIZE = 5000 * 4000;
  NO_BRUSH: TBrushSpec = (Color: 0; Clear: true);
  { Turned text is drawn with this many pixels to one of the canvas. }
  TEXT_ZOOM = 2;

function CanvasGetFontOrientationFunc(AFont: TFont): Integer;
begin
  if AFont is TChartFont then
    Result := TChartFont(AFont).Orientation
  else
    Result := 0;
end;

function ChartColorSysToFPColor(AChartColor: TChartColor): TFPColor;
begin
  Result := ChartColorToFPColor(ColorToRGB(AChartColor));
end;

procedure SortCorners(var AX1, AY1, AX2, AY2: Integer);
var
  t: Integer;
begin
  if AX1 > AX2 then begin
    t := AX1; AX1 := AX2; AX2 := t;
  end;
  if AY1 > AY2 then begin
    t := AY1; AY1 := AY2; AY2 := t;
  end;
end;

procedure MakeStep(var AStep: TPathStep; const APoint: TDoublePoint; AFirst: Boolean);
begin
  AStep := Default(TPathStep);
  if AFirst then
    AStep.Kind := psMove
  else
    AStep.Kind := psLine;
  // The middle of the pixel
  AStep.X := APoint.X + 0.5;
  AStep.Y := APoint.Y + 0.5;
end;

procedure MakeClose(var AStep: TPathStep);
begin
  AStep := Default(TPathStep);
  AStep.Kind := psClose;
end;

{ TChartLayer }

constructor TChartLayer.Create(const ABounds: TRect);
const
  BACKGROUND: array [0..1] of TColor = (clWhite, clBlack);
var
  i: Integer;
begin
  inherited Create;
  FBounds := ABounds;
  FCanvas := TCanvas.Create;
  FCanvas.Context := Self;
  for i := 0 to 1 do begin
    FBitmaps[i] := TBitmap.Create;
    FBitmaps[i].PixelFormat := pf32bit;
    FBitmaps[i].SetSize(ABounds.Width, ABounds.Height);
    with FBitmaps[i].Canvas.Context do begin
      FillRect(Bounds(0, 0, ABounds.Width, ABounds.Height), BACKGROUND[i]);
      Translate(-ABounds.Left, -ABounds.Top);
    end;
  end;
end;

destructor TChartLayer.Destroy;
begin
  FreeAndNil(FBitmaps[0]);
  FreeAndNil(FBitmaps[1]);
  FreeAndNil(FCanvas);
  inherited;
end;

procedure TChartLayer.SaveState;
begin
  FBitmaps[0].Canvas.Context.SaveState;
  FBitmaps[1].Canvas.Context.SaveState;
end;

procedure TChartLayer.RestoreState;
begin
  FBitmaps[0].Canvas.Context.RestoreState;
  FBitmaps[1].Canvas.Context.RestoreState;
end;

procedure TChartLayer.Translate(X, Y: Integer);
begin
  FBitmaps[0].Canvas.Context.Translate(X, Y);
  FBitmaps[1].Canvas.Context.Translate(X, Y);
end;

procedure TChartLayer.ClipRect(const R: TRect);
begin
  FBitmaps[0].Canvas.Context.ClipRect(R);
  FBitmaps[1].Canvas.Context.ClipRect(R);
end;

procedure TChartLayer.FillRect(const R: TRect; Color: TColor);
begin
  FBitmaps[0].Canvas.Context.FillRect(R, Color);
  FBitmaps[1].Canvas.Context.FillRect(R, Color);
end;

procedure TChartLayer.Rectangle(const R: TRect; const Pen: TPenSpec; const Brush: TBrushSpec);
begin
  FBitmaps[0].Canvas.Context.Rectangle(R, Pen, Brush);
  FBitmaps[1].Canvas.Context.Rectangle(R, Pen, Brush);
end;

procedure TChartLayer.RoundRect(const R: TRect; RX, RY: Integer; const Pen: TPenSpec;
  const Brush: TBrushSpec);
begin
  FBitmaps[0].Canvas.Context.RoundRect(R, RX, RY, Pen, Brush);
  FBitmaps[1].Canvas.Context.RoundRect(R, RX, RY, Pen, Brush);
end;

procedure TChartLayer.Ellipse(const R: TRect; const Pen: TPenSpec; const Brush: TBrushSpec);
begin
  FBitmaps[0].Canvas.Context.Ellipse(R, Pen, Brush);
  FBitmaps[1].Canvas.Context.Ellipse(R, Pen, Brush);
end;

procedure TChartLayer.Poly(const Points: Vcl.Backend.TPointArray; Closed: Boolean;
  const Pen: TPenSpec; const Brush: TBrushSpec);
begin
  FBitmaps[0].Canvas.Context.Poly(Points, Closed, Pen, Brush);
  FBitmaps[1].Canvas.Context.Poly(Points, Closed, Pen, Brush);
end;

procedure TChartLayer.DrawText(const R: TRect; const Text: AnsiString; const Font: TFontSpec;
  Align: TAlignment; WordWrap: Boolean);
begin
  FBitmaps[0].Canvas.Context.DrawText(R, Text, Font, Align, WordWrap);
  FBitmaps[1].Canvas.Context.DrawText(R, Text, Font, Align, WordWrap);
end;

procedure TChartLayer.DrawCells(X, Y, CellWidth: Integer; const Text: AnsiString;
  const Font: TFontSpec);
begin
  FBitmaps[0].Canvas.Context.DrawCells(X, Y, CellWidth, Text, Font);
  FBitmaps[1].Canvas.Context.DrawCells(X, Y, CellWidth, Text, Font);
end;

procedure TChartLayer.DrawBitmap(Bitmap: TBackendBitmap; const Dest, Source: TRect;
  Opacity: Byte);
begin
  FBitmaps[0].Canvas.Context.DrawBitmap(Bitmap, Dest, Source, Opacity);
  FBitmaps[1].Canvas.Context.DrawBitmap(Bitmap, Dest, Source, Opacity);
end;

procedure TChartLayer.DrawSteps(const Steps: TPathSteps; const Stroke: TStrokeSpec;
  const Brush: TBrushSpec);
begin
  FBitmaps[0].Canvas.Context.DrawSteps(Steps, Stroke, Brush);
  FBitmaps[1].Canvas.Context.DrawSteps(Steps, Stroke, Brush);
end;

procedure TChartLayer.DrawTextAt(X, Baseline: Double; const Text: AnsiString;
  const Font: TFontSpec; Size: Double);
begin
  FBitmaps[0].Canvas.Context.DrawTextAt(X, Baseline, Text, Font, Size);
  FBitmaps[1].Canvas.Context.DrawTextAt(X, Baseline, Text, Font, Size);
end;

procedure TChartLayer.DrawTextUpAt(Baseline, Y: Double; const Text: AnsiString;
  const Font: TFontSpec; Size: Double);
begin
  FBitmaps[0].Canvas.Context.DrawTextUpAt(Baseline, Y, Text, Font, Size);
  FBitmaps[1].Canvas.Context.DrawTextUpAt(Baseline, Y, Text, Font, Size);
end;

procedure TChartLayer.DrawOn(ACanvas: TCanvas; AOpacity: Byte);
var
  alpha, i, x, y: Integer;
  bmp: TBitmap;
  p: array [0..1] of PByte;
  d: PByte;
begin
  bmp := TBitmap.Create;
  try
    bmp.PixelFormat := pf32bit;
    bmp.AlphaFormat := afDefined;
    bmp.SetSize(FBounds.Width, FBounds.Height);
    for y := 0 to bmp.Height - 1 do begin
      p[0] := FBitmaps[0].ScanLine[y];
      p[1] := FBitmaps[1].ScanLine[y];
      d := bmp.ScanLine[y];
      for x := 0 to bmp.Width - 1 do begin
        // On white a pixel is c*a + 255*(1-a), on black c*a. Green stands for all three.
        alpha := EnsureRange(255 - (p[0][1] - p[1][1]), 0, 255);
        d[3] := alpha;
        if alpha = 0 then
          PCardinal(d)^ := 0
        else
          for i := 0 to 2 do
            d[i] := Min(255, p[1][i] * 255 div alpha);
        Inc(p[0], 4);
        Inc(p[1], 4);
        Inc(d, 4);
      end;
    end;
    ACanvas.Draw(FBounds.Left, FBounds.Top, bmp, AOpacity);
  finally
    bmp.Free;
  end;
end;

{ TCanvasDrawer }

procedure TCanvasDrawer.AddToFontOrientation(ADelta: Integer);
begin
  FOrientation += ADelta;
end;

procedure TCanvasDrawer.ClippingStart(const AClipRect: TRect);
begin
  ClippingStop;
  FClipRect := AClipRect;
  ClippingStart;
end;

procedure TCanvasDrawer.ClippingStart;
begin
  if FClipping or (FCanvas.Context = nil) then exit;
  FClipping := true;
  FCanvas.Context.SaveState;
  FCanvas.Context.ClipRect(FClipRect);
  if FLayer <> nil then begin
    FLayer.SaveState;
    FLayer.ClipRect(FClipRect);
  end;
end;

procedure TCanvasDrawer.ClippingStop;
begin
  if not FClipping then exit;
  FClipping := false;
  FCanvas.Context.RestoreState;
  if FLayer <> nil then
    FLayer.RestoreState;
end;

constructor TCanvasDrawer.Create(ACanvas: TCanvas);
begin
  inherited Create;
  FCanvas := ACanvas;
end;

destructor TCanvasDrawer.Destroy;
begin
  FreeAndNil(FLayer);
  FreeAndNil(FPatternPainter);
  inherited;
end;

{ The lines of a brush with a pattern. The VCL would fill the whole area. }
procedure TCanvasDrawer.DrawHatch(const APoints: array of TDoublePoint);
const
  DISTANCE = 8;
var
  pen: TPenSpec;

  // Lines with NX * x + NY * y = k * ADistance, within the polygon
  procedure DrawLines(NX, NY, ADistance: Integer);
  var
    cuts: array of Double = nil;
    pts: Vcl.Backend.TPointArray = nil;
    a, b, v, vmin, vmax, t: Double;
    count, i, j, k: Integer;
    p, q: TDoublePoint;

    function PointAt(AIndex: Integer): TPoint;
    begin
      // Along is the coordinate in the direction of the line.
      if NY = 0 then
        Result := Types.Point(Round(v), Round(cuts[AIndex]))
      else
        Result := Types.Point(Round(cuts[AIndex]), Round((v - NX * cuts[AIndex]) / NY));
    end;

  begin
    vmin := Infinity;
    vmax := NegInfinity;
    for i := 0 to High(APoints) do begin
      a := NX * APoints[i].X + NY * APoints[i].Y;
      vmin := Min(vmin, a);
      vmax := Max(vmax, a);
    end;
    if vmax - vmin > MAX_COORD div 1000 then exit;
    SetLength(cuts, Length(APoints));
    for k := Ceil(vmin / ADistance) to Floor(vmax / ADistance) do begin
      v := k * ADistance;
      count := 0;
      for i := 0 to High(APoints) do begin
        p := APoints[i];
        q := APoints[(i + 1) mod Length(APoints)];
        a := NX * p.X + NY * p.Y;
        b := NX * q.X + NY * q.Y;
        if (a < v) = (b < v) then continue;
        t := (v - a) / (b - a);
        if NY = 0 then
          a := p.Y + t * (q.Y - p.Y)
        else
          a := p.X + t * (q.X - p.X);
        j := count;
        while (j > 0) and (cuts[j - 1] > a) do begin
          cuts[j] := cuts[j - 1];
          Dec(j);
        end;
        cuts[j] := a;
        Inc(count);
      end;
      i := 0;
      while i + 1 < count do begin
        SetLength(pts, 2);
        pts[0] := PointAt(i);
        pts[1] := PointAt(i + 1);
        GetCanvas.Context.Poly(pts, false, pen, NO_BRUSH);
        Inc(i, 2);
      end;
    end;
  end;

begin
  if Length(APoints) < 3 then exit;
  pen := Default(TPenSpec);
  pen.Color := GetCanvas.Brush.Color;
  pen.Width := Max(1, Scale(1));
  case GetCanvas.Brush.Style of
    bsHorizontal: DrawLines(0, 1, Scale(DISTANCE));
    bsVertical: DrawLines(1, 0, Scale(DISTANCE));
    bsFDiagonal: DrawLines(-1, 1, Scale(DISTANCE));
    bsBDiagonal: DrawLines(1, 1, Scale(DISTANCE));
    bsCross: begin
      DrawLines(0, 1, Scale(DISTANCE));
      DrawLines(1, 0, Scale(DISTANCE));
    end;
    bsDiagCross: begin
      DrawLines(-1, 1, Scale(DISTANCE));
      DrawLines(1, 1, Scale(DISTANCE));
    end;
  end;
end;

procedure TCanvasDrawer.DrawingBegin(const ABoundingBox: TRect);
begin
  FBounds := ABoundingBox;
end;

procedure TCanvasDrawer.DrawingEnd;
begin
  SetTransparency(0);
  ClippingStop;
end;

{ A closed outline with the pen and the brush of the canvas. The points are not rounded. }
procedure TCanvasDrawer.DrawPath(const APoints: array of TDoublePoint);
var
  brush: TBrushSpec;
  i: Integer;
  pen: TPenSpec;
  steps: TPathSteps = nil;
  stroke: TStrokeSpec;
begin
  if Length(APoints) < 2 then exit;
  SetLength(steps, Length(APoints) + 1);
  for i := 0 to High(APoints) do
    MakeStep(steps[i], APoints[i], i = 0);
  MakeClose(steps[High(steps)]);

  brush := GetCanvas.Brush.Spec;
  if not (GetCanvas.Brush.Style in [bsSolid, bsClear]) then begin
    DrawHatch(APoints);
    brush.Clear := true;
  end;
  pen := GetCanvas.Pen.Spec;
  stroke := Default(TStrokeSpec);
  stroke.Color := pen.Color;
  if pen.Dash <> pdClear then
    stroke.Width := pen.Width;
  case GetCanvas.Pen.Style of
    psDash: stroke.Dash := [Double(4), Double(3)];
    psDot: stroke.Dash := [Double(1), Double(2)];
    psDashDot: stroke.Dash := [Double(4), Double(2), Double(1), Double(2)];
    psDashDotDot: stroke.Dash := [Double(4), Double(2), Double(1), Double(2), Double(1), Double(2)];
  else
    ;
  end;
  for i := 0 to High(stroke.Dash) do
    stroke.Dash[i] := stroke.Dash[i] * Max(1, pen.Width);
  GetCanvas.Context.DrawSteps(steps, stroke, brush);
end;

{ Text in any direction. The upper left corner of the text is at AX, AY, and the text is turned
  around it. }
procedure TCanvasDrawer.DrawTurnedText(AX, AY: Integer; const AText: String);
var
  angle, cosA, sinA, fx, fy, sx, sy: Double;
  bmp, src: TBitmap;
  clr: TColor;
  corner, ext, size: TPoint;
  cover: array of Byte = nil;
  d, p: PByte;
  metrics: TTextMetric;
  dc: HDC;
  x, y: Integer;

  function CoverAt(X, Y: Integer): Integer; inline;
  begin
    if (X < 0) or (Y < 0) or (X >= ext.X) or (Y >= ext.Y) then
      Result := 0
    else
      Result := cover[Y * ext.X + X];
  end;

begin
  if FOrientation mod 3600 = FONT_VERTICAL then begin
    // The system can do this one itself.
    dc := GetDC(0);
    try
      SelectFont(dc, GetCanvas.Font);
      GetTextMetrics(dc, metrics);
    finally
      ReleaseDC(0, dc);
    end;
    GetCanvas.Context.DrawTextUpAt(
      AX + metrics.tmAscent, AY, AText, GetCanvas.Font.Spec, Abs(GetCanvas.Font.Height));
    exit;
  end;

  src := TBitmap.Create;
  bmp := TBitmap.Create;
  try
    // Black on white tells how much of each pixel the text covers.
    src.PixelFormat := pf32bit;
    src.Canvas.Font := GetCanvas.Font;
    src.Canvas.Font.Height := src.Canvas.Font.Height * TEXT_ZOOM;
    src.Canvas.Font.Color := clBlack;
    ext := TPoint(src.Canvas.TextExtent(AText));
    if (ext.X <= 0) or (ext.Y <= 0) then exit;
    src.SetSize(ext.X, ext.Y);
    src.Canvas.Context.FillRect(Bounds(0, 0, ext.X, ext.Y), clWhite);
    src.Canvas.Context.DrawText(
      Bounds(0, 0, ext.X, ext.Y), AText, src.Canvas.Font.Spec, taLeftJustify, false);
    SetLength(cover, ext.X * ext.Y);
    for y := 0 to ext.Y - 1 do begin
      p := src.ScanLine[y];
      for x := 0 to ext.X - 1 do begin
        cover[y * ext.X + x] := 255 - (p[0] + p[1] + p[2]) div 3;
        Inc(p, 4);
      end;
    end;

    angle := OrientToRad(FOrientation);
    SinCos(angle, sinA, cosA);
    // The rectangle around the turned text, in pixels of the canvas, seen from AX, AY
    corner.X := Floor((Min(0, ext.X * cosA) + Min(0, ext.Y * sinA)) / TEXT_ZOOM) - 1;
    corner.Y := Floor((Min(0, -ext.X * sinA) + Min(0, ext.Y * cosA)) / TEXT_ZOOM) - 1;
    size.X := Ceil((Abs(ext.X * cosA) + Abs(ext.Y * sinA)) / TEXT_ZOOM) + 3;
    size.Y := Ceil((Abs(ext.X * sinA) + Abs(ext.Y * cosA)) / TEXT_ZOOM) + 3;
    bmp.PixelFormat := pf32bit;
    bmp.AlphaFormat := afDefined;
    bmp.SetSize(size.X * TEXT_ZOOM, size.Y * TEXT_ZOOM);
    clr := ColorToRGB(GetCanvas.Font.Color);
    for y := 0 to bmp.Height - 1 do begin
      d := bmp.ScanLine[y];
      for x := 0 to bmp.Width - 1 do begin
        fx := corner.X * TEXT_ZOOM + x + 0.5;
        fy := corner.Y * TEXT_ZOOM + y + 0.5;
        sx := fx * cosA - fy * sinA - 0.5;
        sy := fx * sinA + fy * cosA - 0.5;
        d[0] := (clr shr 16) and $FF;
        d[1] := (clr shr 8) and $FF;
        d[2] := clr and $FF;
        if (sx > -1) and (sy > -1) and (sx < ext.X) and (sy < ext.Y) then begin
          fx := sx - Floor(sx);
          fy := sy - Floor(sy);
          d[3] := EnsureRange(Round(
            (CoverAt(Floor(sx), Floor(sy)) * (1 - fx) +
             CoverAt(Floor(sx) + 1, Floor(sy)) * fx) * (1 - fy) +
            (CoverAt(Floor(sx), Floor(sy) + 1) * (1 - fx) +
             CoverAt(Floor(sx) + 1, Floor(sy) + 1) * fx) * fy), 0, 255);
        end
        else
          d[3] := 0;
        Inc(d, 4);
      end;
    end;
    GetCanvas.StretchDraw(Bounds(AX + corner.X, AY + corner.Y, size.X, size.Y), bmp);
  finally
    bmp.Free;
    src.Free;
  end;
end;

{ The color that is meant by the default color, paler when transparency has to do without a
  layer }
function TCanvasDrawer.EffColor(AColor, ADefault: TChartColor): TChartColor;
begin
  Result := ColorDef(ColorOrMono(AColor), ADefault);
  if (FTransparency > 0) and (FLayer = nil) then
    Result := BlendColor(ColorToRGB(Result), clWhite, (255 - FTransparency) * 100 div 255);
end;

procedure TCanvasDrawer.Ellipse(AX1, AY1, AX2, AY2: Integer);
begin
  SortCorners(AX1, AY1, AX2, AY2);
  if GetCanvas.Brush.Style in [bsSolid, bsClear] then
    GetCanvas.Ellipse(AX1, AY1, AX2, AY2)
  else
    RadialPie(AX1, AY1, AX2, AY2, 0, 360 * 16);
end;

procedure TCanvasDrawer.FillRect(AX1, AY1, AX2, AY2: Integer);
begin
  SortCorners(AX1, AY1, AX2, AY2);
  if GetCanvas.Brush.Style = bsSolid then
    GetCanvas.FillRect(Rect(AX1, AY1, AX2, AY2))
  else
    DrawHatch([DoublePoint(AX1, AY1), DoublePoint(AX2, AY1),
      DoublePoint(AX2, AY2), DoublePoint(AX1, AY2)]);
end;

function TCanvasDrawer.GetBrushColor: TChartColor;
begin
  Result := GetCanvas.Brush.Color;
end;

function TCanvasDrawer.GetCanvas: TCanvas;
begin
  // When transparency is off, draw directly on canvas for better speed.
  if FLayer <> nil then
    Result := FLayer.Canvas
  else
    Result := FCanvas;
end;

function TCanvasDrawer.GetFontAngle: Double;
begin
  Result := OrientToRad(FOrientation);
end;

function TCanvasDrawer.GetFontColor: TFPColor;
begin
  Result := ChartColorSysToFPColor(GetCanvas.Font.Color);
end;

function TCanvasDrawer.GetFontName: String;
begin
  Result := GetCanvas.Font.Name;
end;

function TCanvasDrawer.GetFontSize: Integer;
begin
  Result := GetCanvas.Font.Size;
end;

function TCanvasDrawer.GetFontStyle: TChartFontStyles;
begin
  Result := GetCanvas.Font.Style;
end;

function TCanvasDrawer.GetPenColor: TChartColor;
begin
  Result := GetCanvas.Pen.Color;
end;

function TCanvasDrawer.GetPenStyle: TPenStyle;
begin
  Result := GetCanvas.Pen.Style;
end;

function TCanvasDrawer.GetPenWidth: Integer;
begin
  Result := GetCanvas.Pen.Width;
end;

procedure TCanvasDrawer.Line(AX1, AY1, AX2, AY2: Integer);
begin
  if (FPatternPainter = nil) or (FPaintingPattern > 0) then begin
    GetCanvas.MoveTo(AX1, AY1);
    GetCanvas.LineTo(AX2, AY2);
  end
  else
  begin
    inc(FPaintingPattern);
    try
      GetCanvas.Pen.Style := psSolid;
      FPatternPainter.Line(AX1, AY1, AX2, AY2);
    finally
      dec(FPaintingPattern);
    end;
  end;
end;

procedure TCanvasDrawer.Line(const AP1, AP2: TPoint);
begin
  Line(AP1.X, AP1.Y, AP2.X, AP2.Y);
end;

procedure TCanvasDrawer.LineTo(AX, AY: Integer);
begin
  if (FPatternPainter = nil) or (FPaintingPattern > 0) then
    GetCanvas.LineTo(AX, AY)
  else
  begin
    inc(FPaintingPattern);
    try
      GetCanvas.Pen.Style := psSolid;
      FPatternPainter.LineTo(AX, AY);
    finally
      dec(FPaintingPattern);
    end;
  end;
end;

procedure TCanvasDrawer.MoveTo(AX, AY: Integer);
begin
  if (FPatternPainter = nil) or (FPaintingPattern > 0) then
    GetCanvas.MoveTo(AX, AY)
  else
  begin
    inc(FPaintingPattern);
    try
      FPatternPainter.MoveTo(AX, AY);
    finally
      dec(FPaintingPattern);
    end;
  end;
end;

procedure TCanvasDrawer.Polygon(
  const APoints: array of TPoint; AStartIndex, ANumPts: Integer);
var
  brush: TBrushSpec;
  dp: array of TDoublePoint = nil;
  i: Integer;
  pts: Vcl.Backend.TPointArray = nil;
begin
  if ANumPts <= 0 then exit;
  brush := GetCanvas.Brush.Spec;
  if not (GetCanvas.Brush.Style in [bsSolid, bsClear]) then begin
    SetLength(dp, ANumPts);
    for i := 0 to ANumPts - 1 do
      dp[i] := DoublePoint(APoints[AStartIndex + i]);
    DrawHatch(dp);
    brush.Clear := true;
  end;
  SetLength(pts, ANumPts);
  for i := 0 to ANumPts - 1 do
    pts[i] := APoints[AStartIndex + i];
  GetCanvas.Context.Poly(pts, true, GetCanvas.Pen.Spec, brush);
end;

procedure TCanvasDrawer.Polyline(
  const APoints: array of TPoint; AStartIndex, ANumPts: Integer);
var
  i: Integer;
  pts: Vcl.Backend.TPointArray = nil;
begin
  if ANumPts <= 0 then exit;
  if (FPatternPainter = nil) or (FPaintingPattern > 0) then begin
    SetLength(pts, ANumPts);
    for i := 0 to ANumPts - 1 do
      pts[i] := APoints[AStartIndex + i];
    GetCanvas.Context.Poly(pts, false, GetCanvas.Pen.Spec, NO_BRUSH);
  end
  else
  begin
    inc(FPaintingPattern);
    try
      GetCanvas.Pen.Style := psSolid;
      FPatternPainter.PolyLine(APoints, AStartIndex, ANumPts);
    finally
      dec(FPaintingPattern);
    end;
  end;
end;

procedure TCanvasDrawer.PrepareSimplePen(AColor: TChartColor);
begin
  with GetCanvas.Pen do begin
    Color := EffColor(AColor, clWindowText);
    Style := psSolid;
    if (scalePen in FScaleItems) then
      Width := Scale(1) else
      Width := 1;
  end;
end;

procedure TCanvasDrawer.PutImage(AX, AY: Integer; AImage: TFPCustomImage);
var
  x, y: Integer;
  bmp: TBitmap;
  c: TFPColor;
  p: PByte;
begin
  if (AImage.Width <= 0) or (AImage.Height <= 0) then exit;
  bmp := TBitmap.Create;
  try
    bmp.PixelFormat := pf32bit;
    bmp.AlphaFormat := afDefined;
    bmp.SetSize(AImage.Width, AImage.Height);
    for y := 0 to AImage.Height - 1 do begin
      p := bmp.ScanLine[y];
      for x := 0 to AImage.Width - 1 do begin
        c := AImage[x, y];
        p[0] := c.Blue shr 8;
        p[1] := c.Green shr 8;
        p[2] := c.Red shr 8;
        p[3] := c.Alpha shr 8;
        Inc(p, 4);
      end;
    end;
    GetCanvas.Draw(AX, AY, bmp);
  finally
    bmp.Free;
  end;
end;

procedure TCanvasDrawer.PutPixel(AX, AY: Integer; AColor: TChartColor);
begin
  GetCanvas.Context.FillRect(Bounds(AX, AY, 1, 1), EffColor(AColor, clWindowText));
end;

procedure TCanvasDrawer.RadialPie(
  AX1, AY1, AX2, AY2: Integer;
  AStartAngle16Deg, AAngleLength16Deg: Integer);
var
  a, first, len, rx, ry: Double;
  c: TDoublePoint;
  count, i: Integer;
  pts: array of TDoublePoint = nil;
begin
  c := DoublePoint((AX1 + AX2 - 1) / 2, (AY1 + AY2 - 1) / 2);
  rx := Abs(AX2 - AX1 - 1) / 2;
  ry := Abs(AY2 - AY1 - 1) / 2;
  first := DegToRad(AStartAngle16Deg / 16);
  len := DegToRad(EnsureRange(AAngleLength16Deg / 16, -360, 360));
  count := Max(2, Ceil(Sqrt(Max(rx, ry)) * Abs(len) * 2));
  if Abs(AAngleLength16Deg) >= 360 * 16 then
    SetLength(pts, count)
  else begin
    SetLength(pts, count + 2);
    pts[count + 1] := c;
  end;
  for i := 0 to Min(count, High(pts)) do begin
    a := first + len * i / count;
    pts[i] := DoublePoint(c.X + rx * Cos(a), c.Y - ry * Sin(a));
  end;
  DrawPath(pts);
end;

procedure TCanvasDrawer.Rectangle(AX1, AY1, AX2, AY2: Integer);
var
  brush: TBrushSpec;
begin
  SortCorners(AX1, AY1, AX2, AY2);
  brush := GetCanvas.Brush.Spec;
  if not (GetCanvas.Brush.Style in [bsSolid, bsClear]) then begin
    DrawHatch([DoublePoint(AX1, AY1), DoublePoint(AX2 - 1, AY1),
      DoublePoint(AX2 - 1, AY2 - 1), DoublePoint(AX1, AY2 - 1)]);
    brush.Clear := true;
  end;
  GetCanvas.Context.Rectangle(Rect(AX1, AY1, AX2, AY2), GetCanvas.Pen.Spec, brush);
end;

procedure TCanvasDrawer.Rectangle(const ARect: TRect);
begin
  Rectangle(ARect.Left, ARect.Top, ARect.Right, ARect.Bottom);
end;

procedure TCanvasDrawer.ReleaseLayer;
var
  layer: TChartLayer;
begin
  if FLayer = nil then exit;
  layer := FLayer;
  FLayer := nil;
  try
    layer.DrawOn(FCanvas, 255 - FTransparency);
  finally
    layer.Free;
  end;
end;

procedure TCanvasDrawer.ResetFont;
begin
  FOrientation := 0;
end;

procedure TCanvasDrawer.SetAntialiasingMode(AValue: TChartAntialiasingMode);
begin
  // The VCL always smooths.
  Unused(AValue);
end;

procedure TCanvasDrawer.SetBrush(ABrush: TBrush);
begin
  with GetCanvas.Brush do begin
    Color := EffColor(ABrush.Color, clWindow);
    Style := ABrush.Style;
  end;
end;

procedure TCanvasDrawer.SetBrushColor(AColor: TChartColor);
begin
  GetCanvas.Brush.Color := EffColor(AColor, clWindow);
end;

procedure TCanvasDrawer.SetBrushParams(
  AStyle: TBrushStyle; AColor: TChartColor);
begin
  GetCanvas.Brush.Color := EffColor(AColor, clWindow);
  GetCanvas.Brush.Style := AStyle;
end;

procedure TCanvasDrawer.SetEnhancedBrokenLines(AValue: Boolean);
begin
  if AValue then
  begin
    if FPatternPainter = nil then
      FPatternPainter := TChartLinePatternPainter.Create(Self);
    FPatternPainter.Prepare(GetPenStyle, GetPenWidth);
  end else
    FreeAndNil(FPatternPainter);
end;

procedure TCanvasDrawer.SetFont(AFont: TFont);
begin
  with GetCanvas.Font do begin
    Assign(AFont);
    Color := EffColor(AFont.Color, clWindowText);
    if scaleFont in FScaleItems then
      Height := Self.Scale(Height);
  end;
  FOrientation := FGetFontOrientationFunc(AFont);
  if FOrientation = 0 then
    FOrientation := CanvasGetFontOrientationFunc(AFont);
end;

procedure TCanvasDrawer.SetPen(APen: TPen);
begin
  with GetCanvas do begin
    if APen = nil then begin
      Pen.Style := psSolid;
      Pen.Width := 1;
    end
    else begin
      Pen.Color := EffColor(APen.Color, clWindowText);
      Pen.Style := APen.Style;
      Pen.Width := APen.Width;
    end;
    if scalePen in FScaleItems then
      Pen.Width := Self.Scale(Pen.Width);

    if Assigned(FPatternPainter) then
      FPatternPainter.Prepare(Pen.Style, Pen.Width);
  end;
end;

procedure TCanvasDrawer.SetPenColor(AColor: TChartColor);
begin
  GetCanvas.Pen.Color := EffColor(AColor, clWindowText);
end;

procedure TCanvasDrawer.SetPenParams(AStyle: TPenStyle; AColor: TChartColor;
  AWidth: Integer = 1);
begin
  GetCanvas.Pen.Style := AStyle;
  GetCanvas.Pen.Width := AWidth;
  GetCanvas.Pen.Color := EffColor(AColor, clWindowText);
  if Assigned(FPatternPainter) then
    FPatternPainter.Prepare(AStyle, AWidth);
end;

procedure TCanvasDrawer.SetPenStyle(AStyle: TPenStyle);
begin
  if AStyle = GetCanvas.Pen.Style then
    exit;
  GetCanvas.Pen.Style := AStyle;
  if Assigned(FPatternPainter) then
    FPatternPainter.Prepare(AStyle, GetCanvas.Pen.Width);
end;

procedure TCanvasDrawer.SetPenWidth(AWidth: Integer);
begin
  GetCanvas.Pen.Width := AWidth;
  if Assigned(FPatternPainter) then
    FPatternPainter.Prepare(GetCanvas.Pen.Style, AWidth);
end;

procedure TCanvasDrawer.SetTransparency(ATransparency: TChartTransparency);
begin
  if (FTransparency = ATransparency) and (ATransparency = 0) then exit;
  // Each call begins a layer of its own, also with the same transparency, so that one series
  // is seen through the next.
  ReleaseLayer;
  inherited;
  if (FTransparency > 0) and (FCanvas.Context <> nil) and not FBounds.IsEmpty and
    (Int64(FBounds.Width) * FBounds.Height <= MAX_LAYER_SIZE)
  then begin
    FLayer := TChartLayer.Create(FBounds);
    FLayer.Canvas.Font := FCanvas.Font;
    FLayer.Canvas.Pen := FCanvas.Pen;
    FLayer.Canvas.Brush := FCanvas.Brush;
    if FClipping then begin
      FLayer.SaveState;
      FLayer.ClipRect(FClipRect);
    end;
  end;
end;

function TCanvasDrawer.SimpleTextExtent(const AText: String): TPoint;
begin
  Result := TPoint(GetCanvas.TextExtent(AText));
end;

procedure TCanvasDrawer.SimpleTextOut(AX, AY: Integer; const AText: String);
var
  ext: TSize;
begin
  if AText = '' then exit;
  if FOrientation mod 3600 <> 0 then
    DrawTurnedText(AX, AY, AText)
  else begin
    ext := GetCanvas.TextExtent(AText);
    GetCanvas.Context.DrawText(
      Bounds(AX, AY, ext.cx, ext.cy), AText, GetCanvas.Font.Spec, taLeftJustify, false);
  end;
end;


{ TScaledCanvasDrawer }

constructor TScaledCanvasDrawer.Create(ACanvas: TCanvas; ACoeff: Double;
  AScaleItems: TScaleItems);
begin
  inherited Create(ACanvas);
  FCoeff := ACoeff;
  FScaleItems := AScaleItems;
end;

function TScaledCanvasDrawer.Scale(ADistance: Integer): Integer;
begin
  Result := Round(FCoeff * ADistance);
end;

end.
