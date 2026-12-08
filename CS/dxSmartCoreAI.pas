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
    FThreadPool: TThreadPool;
    procedure CancelAgent;
    function ConvertResponse(const AResponseText: string): TdxAIChatResponse;
    function ConvertError(const AErrorMessage: string): TdxAIChatResponse;
    function GetCombinedPrompt(const AMessages: IEnumerable<TdxAIChatMessage>): string;
    function ExecuteAgent(const APrompt: string; const ATask: ITask): TdxAIChatResponse;
  public
    constructor Create(AAgent: TAIChatAgent);
    destructor Destroy; override;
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
  // SmartCoreAI sets TThreadPool.Default.Interactive to True. In this mode, TTask.Wait called
  // from the main thread never returns for a task canceled while running, so dxAI cancellation hangs.
  FThreadPool := TThreadPool.Create;
end;

destructor TdxSmartCoreAIChatClient.Destroy;
begin
  CancelAgent;
  FThreadPool.Free;
  inherited Destroy;
end;

procedure TdxSmartCoreAIChatClient.CancelAgent;
begin
  if FAgent.IsBusy then
    FAgent.Cancel;
end;

function TdxSmartCoreAIChatClient.GetResponseAsync(const AMessages: IEnumerable<TdxAIChatMessage>;
  const AOptions: TdxAIChatOptions; const ACancellationToken: TObject): IFuture<TdxAIChatResponse>;
begin
  CancelAgent;
  Result := TTask.Future<TdxAIChatResponse>(
    function: TdxAIChatResponse
    begin
      Result := ExecuteAgent(GetCombinedPrompt(AMessages), TTask.CurrentTask);
    end, FThreadPool);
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

function TdxSmartCoreAIChatClient.ExecuteAgent(const APrompt: string; const ATask: ITask): TdxAIChatResponse;
var
  AAIAgentResult: TAIAgentResult;
begin
  Result := nil;
  TMonitor.Enter(FAgent);
  try
    if ATask.Status = TTaskStatus.Canceled then
      Exit;
    FAgent.NewSession;
    try
      AAIAgentResult := FAgent.Execute(APrompt);
      if (ATask.Status <> TTaskStatus.Canceled) and (AAIAgentResult <> nil) then
        Result := ConvertResponse(AAIAgentResult.OutputText);
    except
      on E: Exception do
        if ATask.Status <> TTaskStatus.Canceled then
          Result := ConvertError(E.Message);
    end;
  finally
    TMonitor.Exit(FAgent);
  end;
end;

end.