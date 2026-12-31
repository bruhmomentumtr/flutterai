// Default location: lib/languages/languages.dart
// User-visible string constants for the entire application (English)

class Languages {
  static const String appTitleMain = 'FlutterAI';
  static const String appSubtitle = 'Your AI Conversational Assistant';

  // services/openrouter_service.dart debug and user text messages
  static const String errorApiKeyNotInitialized =
      'Error: API key not initialized';
  static const String warningEmptyApiKey =
      'Warning: Attempted to initialize OpenRouterService with an empty API key';
  static const String errorApiKeyNotInitializedForTest =
      'Error: API key not initialized for test';
  static const String errorApiKeyNotInitializedFetchingModels =
      'Error: API key not initialized, returning default models';
  static const String errorNoInternetFetchingModels =
      'Error: No internet connection when fetching models';
  static const String errorNetworkConnection =
      'Error: Network connection failed';

  // providers/settings_provider.dart
  static const String msgErrorLoadingSettings = 'Error loading settings';
  static const String msgErrorSavingSettings = 'Error saving settings';

  // providers/bot_provider.dart
  static const String msgErrorLoadingBots = 'Error loading bots';
  static const String msgErrorSavingBots = 'Error saving bots';

  // providers/chat_provider.dart
  static const String msgPleaseSelectBot = 'Please select a bot';

  // welcome_screen.dart & settings_screen.dart
  static const String labelApiKey = 'API Key';
  static const String hintApiKey = 'Enter your OpenRouter or OpenAI API key';
  static const String apiKeyInfo =
      'Your API key is stored securely on your device.';
  static const String buttonContinue = 'Continue';
  static const String buttonSkip = 'Skip';
  static const String errorEnterApiKey = 'Please enter an API key';
  static const String errorInvalidApiKey = 'Invalid API key format';
  static const String successApiKeySaved = 'API key saved successfully';

  // bot_editor_dialog.dart
  static const String titleCreateBot = 'Create Bot';
  static const String titleEditBot = 'Edit Bot';
  static const String labelBotName = 'Bot Name';
  static const String hintBotName = 'Enter bot name';
  static const String errorBotName = 'Please enter a bot name';
  static const String labelModel = 'Model';
  static const String labelSystemPrompt = 'System Prompt';
  static const String hintSystemPrompt = 'Enter system instructions';
  static const String errorSystemPrompt = 'Please enter a system prompt';
  static const String labelTemperature = 'Temperature: ';
  static const String labelTemperatureHelp =
      'Higher values produce creative responses.';
  static const String labelMaxTokens = 'Max Tokens: ';
  static const String labelIcon = 'Icon';
  static const String buttonCancel = 'Cancel';
  static const String buttonCreate = 'Create';
  static const String buttonUpdate = 'Update';

  // widgets/bot_selection.dart
  static const String labelSelectBot = 'Select Bot';

  // widgets/message_input.dart
  static const String msgSelectedImageNotFound =
      'Selected image file not found';
  static const String msgImageLoadError = 'Error loading image';
  static const String msgErrorPickingImage = 'Error selecting image';
  static const String msgTakenPhotoNotSaved = 'Taken photo not saved';
  static const String msgErrorTakingPhoto = 'Error taking photo';
  static const String msgImageNotLoaded = 'Image could not be loaded';
  static const String tooltipAddImage = 'Add Image';
  static const String hintTextMessage = 'Type a message...';
  static const String labelImageReady = 'Image ready to send';
  static const String errorConvertImage =
      'Selected image could not be processed';

  // widgets/markdown_latex_extension.dart
  static const String latexErrorWidget = 'Cannot render LaTeX';
  static const String latexErrorDebug = 'LaTeX render error';
  static const String inlineLatexErrorDebug = 'Inline LaTeX render error';

  // screens/chat_screen.dart
  static const String textSelectBotToStart = 'Select a bot to start chatting';
  static const String textSelectBot = 'Select Bot';
  static const String textNoMessages = 'No messages yet';
  static const String textSendMessageToStart =
      'Send a message below to start the conversation';
  static const String textYourBots = 'Your Bots';
  static const String textAddNewBot = 'Add New Bot';
  static const String textNoBotsConfigured = 'No bots configured yet';
  static const String errorRenderingLatex = 'Error rendering LaTeX';

  // screens/settings_screen.dart
  static const String textSettings = 'Settings';
  static const String textSave = 'Save';
  static const String textReset = 'Reset';
  static const String textResetConfirm = 'Reset all settings to defaults?';
  static const String textYes = 'Yes';
  static const String textNo = 'No';
  static const String textApiKey = 'API Key';
  static const String textApiKeyHint =
      'Enter your OpenRouter or OpenAI API key';
  static const String textApiKeyError = 'API key cannot be empty';
  static const String textTemperature = 'Temperature';
  static const String textTemperatureDesc =
      'Higher values produce creative responses.';
  static const String textMaxTokens = 'Max Tokens';
  static const String textMaxTokensDesc =
      'Maximum tokens for the model response.';
  static const String textSystemPrompt = 'System Prompt';
  static const String textSystemPromptDesc =
      'Instructions sent to the model before the conversation.';
  static const String errorMaxTokensEmpty = 'Please enter max tokens';
  static const String errorMaxTokensPositive =
      'Max tokens must be a positive number';
  static const String textShowRawFormat = 'Show raw format';
  static const String textShowRawFormatDesc =
      'Disable markdown and LaTeX rendering.';

  // Reasoning effort (o1/o3, GPT-5, etc.)
  static const String textReasoningEffort = 'Reasoning Effort';
  static const String textReasoningEffortDesc =
      'How much the model should think before answering. Applied to supporting models (e.g. o1, o3, GPT-5).';
  static const String textReasoningNone = 'None';
  static const String textReasoningLow = 'Low';
  static const String textReasoningMedium = 'Medium';
  static const String textReasoningHigh = 'High';

  // screens/network_error_screen.dart
  static const String textConnectionError = 'Connection error';
  static const String textNoInternet = 'No internet connection';
  static const String textCheckConnection =
      'Please check your network and try again.';
  static const String textChecking = 'Checking...';
  static const String textRetry = 'Retry';

  // screens/session_list_screen.dart
  static const String titleSessionList = 'Sessions';
  static const String labelNoSessions = 'No sessions yet';
  static const String labelNewSession = 'New session';
  static const String labelSelectedSessions = 'selected';
  static const String titleDeleteSession = 'Delete session';
  static const String titleDeleteSessions = 'Delete sessions';
  static const String confirmDeleteSession =
      'Are you sure you want to delete this session?';
  static const String confirmDeleteSessions =
      'sessions will be deleted. Continue?';
  static const String tooltipSelectAll = 'Select all';
  static const String tooltipDeleteSelected = 'Delete selected';
  static const String tooltipDeleteSessions = 'Delete sessions';
  static const String labelDelete = 'Delete';
  static const String labelCancel = 'Cancel';
  static const String labelYesterday = 'Yesterday';

  // bot_editor_dialog.dart
  static const String errorSystemPromptRequired =
      'Please enter a system prompt';
  static const String buttonDeleteBot = 'Delete Bot';
  static const String confirmDeleteBot =
      'Are you sure you want to delete this bot?';

  // Extended UI strings (chat, sessions, settings, bot picker, attachments)
  static const String tooltipNewChat = 'New Chat';
  static const String tooltipRefreshModels = 'Refresh Models';
  static const String tooltipExportMarkdown = 'Copy Chat as Markdown';
  static const String msgExportedToClipboard = 'Chat copied as Markdown';
  static const String msgCopiedToClipboard = 'Copied to clipboard';
  static const String msgSettingsSaved = 'Settings saved';
  static const String msgModelsRefreshed = 'Model list updated';
  static const String msgNoModelsFetched = 'Could not refresh models';
  static const String labelThinkingProcess = 'Reasoning';
  static const String labelThinking = 'Thinking...';
  static const String labelCopy = 'Copy';
  static const String labelCopied = 'Copied';
  static const String labelGallery = 'Photo Library';
  static const String labelCamera = 'Take Photo';
  static const String labelChooseImageSource = 'Attach Image';
  static const String hintSearchModels = 'Search models or bots...';
  static const String hintSearchSessions = 'Search conversations...';
  static const String labelFilterAll = 'All';
  static const String labelFilterFree = 'Free';
  static const String labelFilterCustom = 'Custom';
  static const String labelActive = 'Active';
  static const String labelJustNow = 'Just now';
  static const String labelMessagesCount = 'messages';
  static const String labelStartNewChat = 'Start a new conversation';
  static const String labelApiConfig = 'API Configuration';
  static const String labelDisplay = 'Display';
  static const String labelModelSettings = 'Model Settings';
  static const String labelMaterialYou = 'Material You';
  static const String labelMaterialYouDesc = 'Use system dynamic colors';
  static const String labelThemeMode = 'Theme Mode';
  static const String labelThemeModeDesc = 'Choose your preferred theme';
  static const String labelApiConnected = 'Connected';
  static const String labelApiNotConfigured = 'Not configured';
  static const String labelOpenSettings = 'Open Settings';
  static const String labelDiagnostics = 'Diagnostics';
  static const String labelUsage = 'Spent';
  static const String labelDismiss = 'Dismiss';
  static const String labelSessionFallback = 'Conversation';
  static const String featureMultiModels = 'Multiple AI Models';
  static const String featurePrivacy = 'Privacy First';
  static const String featureFast = 'Fast & Reliable';
  static const String titleSelectModel = 'Select OpenRouter Model';
  static const String hintSearchOpenRouterModels =
      'Search OpenRouter models or type ID...';
  static const String labelUseCustomModel = 'Use custom model ID';
  static const String labelResetDefaultBots = 'Reset default bots';
  static const String confirmResetDefaultBots =
      'Restore the default bot list? Custom bots will be replaced.';
}
