# TAChart
> 아띠 스튜디오 패키지로 만든 TAChart. 앱 안에 차트를 그리는 컴포넌트입니다

선, 막대, 면, 원, 주가, 상자 수염, 거품, 극좌표, 함수, 색 지도 차트를 그립니다. 마우스로 확대하고 옮기며, 점을 누르거나 끌 수 있습니다.

소스는 [라자루스](https://github.com/fpc/Lazarus)의 TAChart(커밋 `27fda25`)에서 가져와 아띠 스튜디오의 VCL에 맞게 고쳤습니다. 원본 프로젝트가 만든 공식 패키지는 아닙니다. 바꾼 것은 [원본과 다른 점](#원본과-다른-점)에 있습니다.

## 설치

아띠 스튜디오의 **Component > Install Packages**에서 **Add from GitHub...**를 누르고 `saaksin/tachart`를 더합니다. 팔레트에 **Chart** 쪽이 생깁니다. 필요한 [lcl-compat](https://github.com/SaAkSin/lcl-compat)은 함께 설치됩니다.

폼에 놓지 않고 코드에서만 쓰려면 **Project > Manage Packages...**나 터미널에서 설치합니다.

```sh
arti add saaksin/tachart
```

## 사용 예

`TChart`를 폼에 놓고 두 번 누르면 시리즈를 더하고, 지우고, 순서를 바꾸는 창이 열립니다. 고른 시리즈의 속성은 오브젝트 인스펙터에서 바꿉니다. `TChartToolset`과 `TChartAxisTransformations`도 두 번 눌러 엽니다.

```pascal
uses
  TAGraph, TASeries;

procedure TForm1.FormCreate(Sender: TObject);
begin
  Chart1LineSeries1.AddXY(1, 10, '1월');
  Chart1LineSeries1.AddXY(2, 30, '2월');
  Chart1LineSeries1.AddXY(3, 20, '3월');
end;
```

폼에 놓지 않고 코드로도 만듭니다.

```pascal
uses
  Vcl.Imaging.pngimage, TAGraph, TASeries, TAChartUtils;

procedure TForm1.DrawClick(Sender: TObject);
var
  Chart: TChart;
  Pie: TPieSeries;
begin
  Chart := TChart.Create(Self);
  Chart.Parent := Self;
  Chart.Align := alClient;
  Chart.LeftAxis.Visible := False;
  Chart.BottomAxis.Visible := False;
  Pie := TPieSeries.Create(Self);
  Pie.AddPie(3, '사과', clRed);
  Pie.AddPie(5, '귤', clYellow);
  Pie.Marks.Style := smsLabelPercent;
  Chart.AddSeries(Pie);
  Chart.SaveToFile(TPngImage, 'chart.png');
end;
```

| 컴포넌트 | 하는 일 |
| --- | --- |
| `TChart` | 차트 |
| `TListChartSource`, `TSortedChartSource` | 여러 시리즈가 함께 쓰는 점의 목록 |
| `TDbChartSource` | 데이터셋의 필드에서 점을 읽습니다 |
| `TRandomChartSource`, `TUserDefinedChartSource`, `TCalculatedChartSource` | 임의의 값, 이벤트로 주는 값, 다른 목록에서 계산한 값 |
| `TIntervalChartSource`, `TDateTimeIntervalChartSource` | 축의 눈금, 날짜 눈금 |
| `TChartToolset` | 마우스와 휠로 하는 일: 확대, 옮기기, 점 누르기, 끌기, 힌트, 거리 재기 |
| `TChartAxisTransformations` | 로그 축 등. 시리즈의 `AxisIndexX`, `AxisIndexY`를 그 축으로 정해야 합니다 |
| `TChartStyles` | 쌓은 막대나 면의 색 |
| `TChartLegendPanel` | 차트 밖에 두는 범례 |
| `TChartLiveView` | 늘 가장 새로운 점을 보여 줍니다 |
| `TChartExtentLink` | 여러 차트를 함께 확대하고 옮깁니다 |

도구를 따로 정하지 않으면 왼쪽 단추로 끌어 확대하고, 오른쪽 단추로 끌어 옮기고, 한 번 눌러 전체를 봅니다.

## 원본과 다른 점

LCL 대신 아띠 스튜디오의 VCL을 씁니다.

없는 것:

- `TChartComboBox`, `TChartListBox`, `TChartImageList`, `TChartNavPanel`, `TChartNavScrollBar`
- SVG, OpenGL, AggPas, BGRABitmap, fpvectorial, 메타파일로 그리는 것. VCL의 `TCanvas`에만 그립니다.
- 끌어 놓기 이벤트, 펜의 `EndCap`과 `JoinStyle`, 사용자가 만든 펜과 브러시의 무늬
- 도구의 XOR 그리기. 도구는 언제나 차트를 다시 그려 보여 줍니다.

다른 것:

- 글꼴은 기울기(`Orientation`)가 있는 `TChartFont`입니다. `TFont`를 물려받습니다.
- `TDataPointHintTool`은 힌트를 따로 띄우지 않고 차트 안에 그립니다.
- 투명도가 같은 시리즈가 겹치면 뒤의 것이 비칩니다. 원본에서는 앞의 것만 보입니다.
- `ZPosition`이 같은 시리즈는 넣은 순서대로 그려져서 나중에 넣은 것이 위에 놓입니다. 원본에서는 순서가 뒤바뀔 수 있습니다. 범례에서 순서 번호가 같은 항목도 마찬가지입니다.
- 클립보드에는 PNG로 넣습니다.
- 디자이너의 시리즈, 도구, 축 변환 창을 새로 만들었습니다.

소스의 차이는 모두 `scripts/arti.patch`에 있습니다.

## 버전

원본은 라자루스와 함께 나와 따로 버전이 없으므로, 이 패키지의 버전을 매깁니다. 원본의 새 소스를 가져올 때는 라자루스의 태그나 커밋을 적습니다.

```sh
scripts/update.sh 27fda25d75b0a75b681d8c818da161dd52f7234a
git diff
tests/run.sh
```

## 시험

Free Pascal 3.2.4, 아띠 스튜디오의 소스, [lcl-compat](https://github.com/SaAkSin/lcl-compat)이 필요합니다. 옆 폴더에 없으면 `ARTI_STUDIO`와 `LCL_COMPAT`에 위치를 적습니다. 모든 시리즈를 그리고 모든 도구를 써 보며, 원본의 시험(`tests/upstream`)도 함께 돌립니다. 화면 없이 리눅스에서도 됩니다.

```sh
tests/run.sh
```

`tests/ChartPicture.dpr`은 차트 여섯 개를 PNG 파일로 그려, 화면에 어떻게 보이는지 눈으로 볼 때 씁니다.

## 라이선스

원본과 같은 수정된 LGPL 2입니다. 링크 예외가 있어, 이 유닛을 쓰는 프로그램의 라이선스는 자유롭게 정할 수 있고 소스를 공개하지 않아도 됩니다. 이 유닛을 고쳐서 배포하면 고친 소스를 공개해야 합니다.

| 파일 | 내용 |
| --- | --- |
| [COPYING.modifiedLGPL.txt](COPYING.modifiedLGPL.txt) | 링크 예외 |
| [COPYING.LGPL.txt](COPYING.LGPL.txt) | LGPL 전문 |

저작권은 각 유닛의 머리말에 적힌 사람들에게 있습니다. 이 저장소에서 더한 스크립트와 시험도 같은 라이선스입니다.
