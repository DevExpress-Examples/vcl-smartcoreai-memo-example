unit dxSmartCoreAI;

interface

uses
  System.Threading, System.Classes, System.SysUtils,
  dxAI, dxAI.Commands.Text,
  SmartCoreAI.Comp;

type

  { TdxSmartCoreAIChatClient }

  TdxSmartCoreAIChatClient = class(TdxAIChatClient)
  private
    FAgent: TAIChatAgent;
    function ConvertResponse(const AResponseText: string): TdxAIChatResponse;
    function ConvertError(const AErrorMessage: string): TdxAIChatResponse;
    function GetCombinedPrompt(const AMessages: IEnumerable<TdxAIChatMessage>): string;
    function PerformChatRequest(const AMessages: IEnumerable<TdxAIChatMessage>;
      const AOptions: TdxAIChatOptions): TdxAIChatResponse;
  public
    constructor Create(AAgent: TAIChatAgent);
    function GetResponseAsync(const AMessages: IEnumerable<TdxAIChatMessage>; const AOptions: TdxAIChatOptions = nil;
      const ACancellationToken: TObject = nil): IFuture<TdxAIChatResponse>; override;
  end;

implementation

{ TdxSmartCoreAIChatClient }

constructor TdxSmartCoreAIChatClient.Create(AAgent: TAIChatAgent);
begin
  inherited Create;
  if AAgent = nil then
    raise EArgumentException.Create('AAgent cannot be nil');
  FAgent := AAgent;
end;

function TdxSmartCoreAIChatClient.GetResponseAsync(const AMessages: IEnumerable<TdxAIChatMessage>;
  const AOptions: TdxAIChatOptions; const ACancellationToken: TObject): IFuture<TdxAIChatResponse>;
begin
  Result := TTask.Future<TdxAIChatResponse>(
    function: TdxAIChatResponse
    begin
      Result := PerformChatRequest(AMessages, AOptions);
    end);
end;

function TdxSmartCoreAIChatClient.ConvertResponse(const AResponseText: string): TdxAIChatResponse;
var
  AMessage: TdxAIChatMessage;
begin
  AMessage := TdxAIChatMessage.Create(TdxAIChatRole.Assistant, AResponseText);
  Result := TdxAIChatResponse.Create(AMessage, TdxAIChatFinishReason.Stop);
end;

function TdxSmartCoreAIChatClient.ConvertError(const AErrorMessage: string): TdxAIChatResponse;
var
  AMessage: TdxAIChatMessage;
begin
  AMessage := TdxAIChatMessage.Create(TdxAIChatRole.Assistant, AErrorMessage);
  Result := TdxAIChatResponse.Create(AMessage, TdxAIChatFinishReason.Error);
end;

function TdxSmartCoreAIChatClient.GetCombinedPrompt(const AMessages: IEnumerable<TdxAIChatMessage>): string;
var
  AMessage: TdxAIChatMessage;
  AStrings: TStrings;
begin
  Result := '';
  AStrings := TStringList.Create;
  try
    for AMessage in AMessages do
      AStrings.Add(AMessage.Text);
    Result := AStrings.Text;
  finally
    AStrings.Free;
  end;
end;

function TdxSmartCoreAIChatClient.PerformChatRequest(const AMessages: IEnumerable<TdxAIChatMessage>;
  const AOptions: TdxAIChatOptions): TdxAIChatResponse;
var
  ACombinedPrompt: string;
  AAIAgentResult: TAIAgentResult;
begin
  TMonitor.Enter(FAgent);
  try
    FAgent.NewSession;
    ACombinedPrompt := GetCombinedPrompt(AMessages);
    try
      AAIAgentResult := FAgent.Execute(ACombinedPrompt);
      Result := ConvertResponse(AAIAgentResult.OutputText);
    except
      on E: Exception do
        Result := ConvertError(E.Message);
    end;
  finally
    TMonitor.Exit(FAgent);
  end;
end;

end.