unit Main;

interface

uses
  System.SysUtils, cxControls, Vcl.Forms, Vcl.Controls, cxTextEdit, cxMemo, cxGraphics, cxLookAndFeels,
  cxLookAndFeelPainters, cxContainer, cxEdit, System.Classes, dxAI, SmartCoreAI.Types,
  SmartCoreAI.Driver.OpenAI, SmartCoreAI.Driver.Gemini,
  dxSmartCoreAI, System.JSON.Types, System.JSON, SmartCoreAI.Exceptions,
  SmartCoreAI.Mapping, SmartCoreAI.Driver.Models, SmartCoreAI.Comp;

type
  TSmartCoreAIDemoMainForm = class(TForm)
    cxMemo: TcxMemo;
    AIConnection1: TAIConnection;
    AIChatAgent1: TAIChatAgent;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
  private
    FClient: TdxAIChatClient;
  end;

var
  SmartCoreAIDemoMainForm: TSmartCoreAIDemoMainForm;

implementation

{$R *.dfm}

procedure TSmartCoreAIDemoMainForm.FormCreate(Sender: TObject);
begin
  if AIChatAgent1.Model.IsEmpty then
    AIChatAgent1.Model := 'gpt-5-nano';

  FClient := TdxSmartCoreAIChatClient.Create(AIChatAgent1);
  TdxAIChatClients.AddChatClient(FClient);
end;

procedure TSmartCoreAIDemoMainForm.FormDestroy(Sender: TObject);
begin
  TdxAIChatClients.DeleteChatClient(FClient);
end;

end.
