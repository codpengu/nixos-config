{
  config.lmstudio = {
    name = "LM Studio";
    package = "@opencode/ai/providers/openai-compatible";
    settings = {
      baseURL = "http://127.0.0.1:1234/v1";
      apiKey = "lm-studio";
    };
    models."ukisai_swift-qwen4-35b-a3b" = {
      name = "Swift Qwen4 35B A3B (LM Studio)";
      capabilities = {
        tools = true;
        input = [ "text" ];
        output = [ "text" ];
      };
      limit = {
        context = 8192;
        output = 2048;
      };
    };
  };
}
