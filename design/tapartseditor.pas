{ The window of the designer for the parts of a component: the series of a chart, the tools of a
  toolset, the transformations of an axis. Programs do not use this unit.

  This file is part of the package of TAChart for Arti Studio, and has the same license.
  See COPYING.modifiedLGPL.txt. }
unit TAPartsEditor;

interface

uses
  Classes, Vcl.Controls, Vcl.StdCtrls, Vcl.Menus, Vcl.Forms, DesignIntf, DesignEditors,
  TAChartUtils;

type
  { What differs between the kinds of parts }
  TPartsKind = class
  public
    function Title: string; virtual; abstract;
    { The classes that Add offers }
    function Registry: TClassRegistry; virtual; abstract;
    function PartsOf(Owner: TComponent): TFPList; virtual; abstract;
    procedure Add(Owner, Part: TComponent); virtual; abstract;
  end;

  TPartsForm = class(TForm)
  private
    FDesigner: IDesigner;
    FKind: TPartsKind;
    FComponent: TComponent;
    FList: TListBox;
    FMenu: TPopupMenu;
    FUpdating: Boolean;
    function AddButton(const Text: string; Index: Integer; Handler: TNotifyEvent): TButton;
    procedure AddClick(Sender: TObject);
    procedure AddItemClick(Sender: TObject);
    procedure DeleteClick(Sender: TObject);
    procedure UpClick(Sender: TObject);
    procedure DownClick(Sender: TObject);
    procedure ListClick(Sender: TObject);
    procedure FormActivated(Sender: TObject);
    procedure FormClosed(Sender: TObject; var Action: TCloseAction);
    procedure MovePart(By: Integer);
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor CreateFor(AComponent: TComponent; AKind: TPartsKind;
      const ADesigner: IDesigner);
    destructor Destroy; override;
    { Shows the parts as they are now, with the one chosen that is given }
    procedure UpdateList(Chosen: TComponent = nil);
    function AddPart(AClass: TComponentClass): TComponent;
    function ChosenPart: TComponent;
    procedure DeletePart;
    property List: TListBox read FList;
  end;

{ The window for the component, which is opened when there is none. The kind belongs to it. }
function ShowParts(AComponent: TComponent; AKind: TPartsKind;
  const ADesigner: IDesigner): TPartsForm;

implementation

uses
  SysUtils, TAChartStrConsts;

var
  Windows: TFPList;

function ShowParts(AComponent: TComponent; AKind: TPartsKind;
  const ADesigner: IDesigner): TPartsForm;
var
  I: Integer;
begin
  for I := 0 to Windows.Count - 1 do
  begin
    Result := TPartsForm(Windows[I]);
    if Result.FComponent = AComponent then
    begin
      AKind.Free;
      Result.UpdateList(Result.ChosenPart);
      Result.Show;
      Result.BringToFront;
      Exit;
    end;
  end;
  Result := TPartsForm.CreateFor(AComponent, AKind, ADesigner);
  Result.Show;
end;

constructor TPartsForm.CreateFor(AComponent: TComponent; AKind: TPartsKind;
  const ADesigner: IDesigner);
var
  I: Integer;
  Item: TMenuItem;
begin
  inherited CreateNew(Application);
  Windows.Add(Self);
  FKind := AKind;
  FDesigner := ADesigner;
  FComponent := AComponent;
  FComponent.FreeNotification(Self);
  Position := poScreenCenter;
  ClientWidth := 372;
  ClientHeight := 300;
  OnClose := FormClosed;
  OnActivate := FormActivated;
  AddButton(rsAdd, 0, AddClick);
  AddButton(rsDelete, 1, DeleteClick);
  AddButton(rsMoveUp, 2, UpClick);
  AddButton(rsMoveDown, 3, DownClick);
  FList := TListBox.Create(Self);
  FList.Parent := Self;
  FList.SetBounds(10, 42, 352, 248);
  FList.Anchors := [akLeft, akTop, akRight, akBottom];
  FList.OnClick := ListClick;
  FMenu := TPopupMenu.Create(Self);
  for I := 0 to FKind.Registry.Count - 1 do
  begin
    { Classes without a name are only there for old form files. }
    if FKind.Registry.GetCaption(I) = '' then Continue;
    Item := TMenuItem.Create(Self);
    Item.Caption := FKind.Registry.GetCaption(I);
    Item.Tag := I;
    Item.OnClick := AddItemClick;
    FMenu.Items.Add(Item);
  end;
  UpdateList;
end;

destructor TPartsForm.Destroy;
begin
  Windows.Remove(Self);
  FKind.Free;
  inherited Destroy;
end;

function TPartsForm.AddButton(const Text: string; Index: Integer;
  Handler: TNotifyEvent): TButton;
begin
  Result := TButton.Create(Self);
  Result.Parent := Self;
  Result.Caption := Text;
  Result.SetBounds(10 + Index * 90, 8, 82, 25);
  Result.OnClick := Handler;
end;

procedure TPartsForm.Notification(AComponent: TComponent; Operation: TOperation);
var
  Index: Integer;
begin
  inherited Notification(AComponent, Operation);
  if (Operation <> opRemove) or (csDestroying in ComponentState) then Exit;
  if AComponent = FComponent then
  begin
    { The form was closed, or was read again. }
    FComponent := nil;
    FDesigner := nil;
    FList.Items.Clear;
    Release;
    Exit;
  end;
  Index := FList.Items.IndexOfObject(AComponent);
  if Index >= 0 then
    FList.Items.Delete(Index);
end;

procedure TPartsForm.UpdateList(Chosen: TComponent);
var
  Parts: TFPList;
  Part: TComponent;
  I: Integer;
begin
  if (FComponent = nil) or FUpdating then Exit;
  FUpdating := True;
  try
    Caption := FKind.Title + ' - ' + FComponent.Name;
    Parts := FKind.PartsOf(FComponent);
    FList.Items.BeginUpdate;
    try
      FList.Items.Clear;
      for I := 0 to Parts.Count - 1 do
      begin
        Part := TComponent(Parts[I]);
        Part.FreeNotification(Self);
        FList.Items.AddObject(Part.Name, Part);
      end;
    finally
      FList.Items.EndUpdate;
    end;
    FList.ItemIndex := FList.Items.IndexOfObject(Chosen);
  finally
    FUpdating := False;
  end;
end;

function TPartsForm.ChosenPart: TComponent;
begin
  Result := nil;
  if FList.ItemIndex >= 0 then
    Result := TComponent(FList.Items.Objects[FList.ItemIndex]);
end;

function TPartsForm.AddPart(AClass: TComponentClass): TComponent;
begin
  Result := AClass.Create(FDesigner.Root);
  try
    Result.Name := FDesigner.UniqueName('T' + FComponent.Name + Copy(AClass.ClassName, 2, MaxInt));
    FKind.Add(FComponent, Result);
  except
    Result.Free;
    raise;
  end;
  UpdateList(Result);
  FDesigner.SelectComponent(Result);
  FDesigner.Modified;
end;

procedure TPartsForm.DeletePart;
var
  Part: TComponent;
  Index: Integer;
begin
  Part := ChosenPart;
  if Part = nil then Exit;
  Index := FList.ItemIndex;
  FDesigner.SelectComponent(FComponent);
  Part.Free;
  if Index >= FList.Items.Count then
    Index := FList.Items.Count - 1;
  FList.ItemIndex := Index;
  if ChosenPart <> nil then
    FDesigner.SelectComponent(ChosenPart);
  FDesigner.Modified;
end;

procedure TPartsForm.MovePart(By: Integer);
var
  Part: TComponent;
begin
  Part := ChosenPart;
  if (Part = nil) or (FList.ItemIndex + By < 0) or
    (FList.ItemIndex + By >= FList.Items.Count) then Exit;
  TIndexedComponent(Part).Index := TIndexedComponent(Part).Index + By;
  UpdateList(Part);
  FDesigner.Modified;
end;

procedure TPartsForm.AddClick(Sender: TObject);
begin
  FMenu.PopupAt(Self, TControl(Sender).Left, TControl(Sender).Top + TControl(Sender).Height);
end;

procedure TPartsForm.AddItemClick(Sender: TObject);
begin
  AddPart(TComponentClass(FKind.Registry.GetClass(TMenuItem(Sender).Tag)));
end;

procedure TPartsForm.DeleteClick(Sender: TObject);
begin
  DeletePart;
end;

procedure TPartsForm.UpClick(Sender: TObject);
begin
  MovePart(-1);
end;

procedure TPartsForm.DownClick(Sender: TObject);
begin
  MovePart(1);
end;

procedure TPartsForm.ListClick(Sender: TObject);
begin
  if not FUpdating and (ChosenPart <> nil) then
    FDesigner.SelectComponent(ChosenPart);
end;

{ A part may have a new name from the Object Inspector. }
procedure TPartsForm.FormActivated(Sender: TObject);
begin
  UpdateList(ChosenPart);
end;

procedure TPartsForm.FormClosed(Sender: TObject; var Action: TCloseAction);
begin
  Action := caFree;
end;

initialization
  Windows := TFPList.Create;

finalization
  Windows.Free;

end.
