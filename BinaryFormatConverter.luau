-- creator @secmentation
-- rewritten, fixed, optimized by @sanctumuser

local Converter = {NexVersion = "1.0.3", ReferentPrefix = "NEX"}
local Pairs, IPairs, Next, PCall, Type, ToNumber, ToString = pairs, ipairs, next, pcall, type, tonumber, tostring
local Assert, Error = assert, error
local SPack, SUnpack = string.pack, string.unpack
local TConcat, TCreate, TSort, TFreeze = table.concat, table.create, table.sort, table.freeze
local MFloor, MAbs, MCeil, MMin = math.floor, math.abs, math.ceil, math.min
local Huge = math.huge
local SChar, SFmt, SFind, SSub, SByte, SRep = string.char, string.format, string.find, string.sub, string.byte, string.rep
local Rsh, BAnd, BOr, LSh = bit32.rshift, bit32.band, bit32.bor, bit32.lshift
local BufCreate, BufFromString, BufToString, BufCopy = buffer.create, buffer.fromstring, buffer.tostring, buffer.copy
local BufReadString, BufWriteString = buffer.readstring, buffer.writestring
local ReadU8, ReadU16, ReadU32, ReadF32 = buffer.readu8, buffer.readu16, buffer.readu32, buffer.readf32
local WriteU8, WriteU32, WriteF32 = buffer.writeu8, buffer.writeu32, buffer.writef32
local HttpService = game:GetService("HttpService")
local EncodingService = game:GetService("EncodingService")
local Chr = TCreate(256)

local function Base64Encode(S)
	if S == "" then
		return ""
	end
	return BufToString(EncodingService:Base64Encode(BufFromString(S)))
end

local function Raw64Decode(S)
	if S == "" then
		return ""
	end
	local Ok, Result = PCall(EncodingService.Base64Decode, EncodingService, BufFromString(S))
	if Ok then
		return BufToString(Result)
	end
	return crypt.base64decode(S)
end

local Hash = crypt.hash

for I = 0, 255 do
	Chr[I] = SChar(I)
end

local function Base64Decode(S)
	return Raw64Decode((S:gsub("[^%w%+/=]", "")))
end

local function HexToBytes(Hex)
	return (Hex:gsub("%x%x", function(Pair)
		return SChar(ToNumber(Pair, 16))
	end))
end

local function NewBlobKey(Blob)
	local Ok, Hex = PCall(Hash, Blob, "md5")
	local Key = (Ok and Type(Hex) == "string") and HexToBytes(Hex) or ""
	if #Key ~= 16 then
		local G = HttpService:GenerateGUID(false):gsub("-", "")
		local B = TCreate(16)
		for I = 1, 16 do
			B[I] = SChar(ToNumber(G:sub(I * 2 - 1, I * 2), 16))
		end
		Key = TConcat(B)
	end
	return Key
end

local ContentProps = {
	SoundId = true, Image = true, HoverImage = true, PressedImage = true,
	Texture = true, LinkedSource = true, MeshId = true, TextureId = true, TextureID = true,
	SkyboxBk = true, SkyboxDn = true, SkyboxFt = true, SkyboxLf = true, SkyboxRt = true, SkyboxUp = true,
	AnimationId = true, ShirtTemplate = true, PantsTemplate = true, ContentId = true,
	GraphicId = true, OverlayTextureId = true, BaseTextureId = true, NormalMap = true,
	VideoSource = true, AssetId = true,
	EmissiveMaskContent = true, ColorMaskContent = true, MetalnessContent = true,
	RoughnessContent = true, NormalContent = true,
	Video = true, Asset = true,
	ColorMap = true, MetalnessMap = true, RoughnessMap = true,
	CageMeshId = true, ReferenceMeshId = true,
	Graphic = true,
	BackAccessory = true, FaceAccessory = true, FrontAccessory = true,
	HairAccessory = true, HatAccessory = true, NeckAccessory = true,
	ShouldersAccessory = true, WaistAccessory = true,
	Face = true, GraphicTShirt = true,
}

local BinaryStringProps = {
	AttributesSerialize = true, Tags = true, PhysicsData = true, PhysicsGrid = true,
	LevelOfDetailData = true, TerrainColors = true, TerrainMaterialColors = true,
	SmoothGrid = true, ClusterGrid = true, CollisionGroupData = true,
	MaterialColors = true, HiddenServices = true, VisibleServices = true,
}

local NetAssetProps = {SolidMeshHolder = true}

local ServiceClasses = {
	AccountService = true, AchievementService = true, ActivityHistoryEventService = true, AdService = true, AnalyticsService = true,
	AnimationClipProvider = true, AnimationFromVideoCreatorService = true, AnimationFromVideoCreatorStudioService = true,
	AnnotationsService = true, AppAgeSignalsService = true, AppLifecycleObserverService = true, AppRatingPromptService = true,
	AppStorageService = true, AppUpdateService = true, AssetCounterService = true, AssetDeliveryProxy = true, AssetImportService = true,
	AssetManagerService = true, AssetQualityService = true, AssetService = true, AudioFocusService = true, AuroraScriptService = true,
	AuroraService = true, AvatarChatService = true, AvatarCreationService = true, AvatarEditorService = true, AvatarImportService = true,
	AvatarSettings = true, BadgeService = true, BrowserService = true, BugReporterService = true, BulkImportService = true,
	CSGDictionaryService = true, CacheableContentProvider = true, CalloutService = true, CaptureService = true, ChangeHistoryService = true,
	ChangeHistoryStreamingService = true, Chat = true, CloudCRUDService = true, CloudExecutionService = true, ClusterPacketCache = true,
	CollaboratorsService = true, CollectionService = true, CommerceService = true, ConfigService = true, ConfigureServerService = true,
	ConnectivityService = true, ContentProvider = true, ContextActionService = true, ControllerService = true, CookiesService = true,
	CoreGui = true, CoreGuiConfiguration = true, CorePackages = true, CoreScriptDebuggingManagerHelper = true, CoreScriptSyncService = true,
	CreationDBService = true, CreatorStoreService = true, CrossDMScriptChangeListener = true, DataModelPatchService = true,
	DataStoreService = true, Debris = true, DebugSettings = true, DebuggablePluginWatcher = true, DebuggerConnectionManager = true,
	DebuggerManager = true, DebuggerUIService = true, DeferredAssetManagerService = true, DesignFoundationsService = true,
	DeviceIdService = true, DraftsService = true, DraggerService = true, EditableService = true, EncodingService = true,
	EventIngestService = true, ExampleV2Service = true, ExperienceAuthService = true, ExperienceNotificationService = true,
	ExperienceService = true, ExperienceStateCaptureService = true, ExperienceStateRecordingService = true, ExplorerServiceVisibilityService = true,
	FaceAnimatorService = true, FacialAgeEstimationService = true, FacialAnimationRecordingService = true, FacialAnimationStreamingServiceV2 = true,
	FeatureRestrictionManager = true, FileManagerService = true, FileSyncReplicationService = true, FlagStandService = true,
	FlyweightService = true, FriendService = true, GamePassService = true, GameSettings = true, GamepadService = true, GenerationService = true,
	GenericChallengeService = true, Geometry = true, GeometryService = true, GongService = true, GroupService = true, GuiService = true,
	GuidRegistryService = true, HSRDataContentProvider = true, HapticService = true, HarmonyService = true, HeapProfilerService = true,
	HeatmapQueryService = true, HeatmapService = true, HeightmapImporterService = true, Hopper = true, HttpRbxApiService = true,
	HttpService = true, ILegacyStudioBridge = true, IXPService = true, ImageScreenCaptureService = true, IncrementalPatchBuilder = true,
	InsertService = true, InstanceExtensionsService = true, InstanceFileSyncService = true, InternalMessagingService = true,
	InternalMessagingServiceVerifier = true, InternalSyncService = true, JointsService = true, KeyboardService = true,
	KeyframeSequenceProvider = true, LSPFileSyncService = true, LanguageService = true, LegacyStudioBridge = true, Lighting = true,
	LinkingService = true, LiveScriptingService = true, LiveSyncService = true, LocalStorageService = true, LocalizationService = true,
	LodDataService = true, LogReporterService = true, LogService = true, LoginService = true, LuaSettings = true, LuaWebService = true,
	LuauScriptAnalyzerService = true, MLModelDeliveryService = true, MLService = true, MarketplaceService = true, MatchmakingService = true,
	MaterialGenerationService = true, MaterialService = true, MemStorageService = true, MemoryStoreService = true, MeshContentProvider = true,
	MessageBusService = true, MessagingService = true, MetaBreakpointManager = true, MicroProfilerService = true, ModerationService = true,
	MouseService = true, NetworkClient = true, NetworkServer = true, NetworkSettings = true, NonReplicatedCSGDictionaryService = true,
	NotificationService = true, OmniRecommendationsService = true, OpenCloudService = true, PackageService = true, PackageUIService = true,
	Packages = true, PartyEmulatorService = true, PatchBundlerFileWatch = true, PathfindingService = true, PerformanceControlService = true,
	PermissionsService = true, PhysicsService = true, PhysicsSettings = true, PlaceAssetIdsService = true, PlaceStatsService = true,
	PlacesService = true, PlatformCloudStorageService = true, PlatformFriendsService = true, PlatformLibraries = true,
	PlayerDataService = true, PlayerEmulatorService = true, PlayerHydrationService = true, PlayerViewService = true,
	Players = true, PluginConnectionService = true, PluginDebugService = true, PluginGuiService = true, PluginManagementService = true,
	PluginPolicyService = true, PointsService = true, PolicyService = true, Preloaded = true, ProceduralBehaviorSchedulerService = true,
	ProcessInstancePhysicsService = true, ProximityPromptService = true, PublishService = true, RbxAnalyticsService = true,
	RecommendationService = true, ReflectionService = true, RemoteCommandService = true, RemoteCursorService = true,
	RemoteDebuggerServer = true, RenderSettings = true, ReplicatedFirst = true, ReplicatedStorage = true, RibbonNotificationService = true,
	RobloxPluginGuiService = true, RobloxReplicatedStorage = true, RobloxServerStorage = true, RolloutValidationService = true,
	RomarkRbxAnalyticsService = true, RomarkService = true, RtMessagingService = true, RunService = true, RuntimeContentService = true,
	RuntimeScriptService = true, SafetyService = true, SceneAnalysisService = true, ScriptChangeService = true, ScriptCloneWatcher = true,
	ScriptCloneWatcherHelper = true, ScriptCommitService = true, ScriptContext = true, ScriptDebuggerService = true,
	ScriptEditorService = true, ScriptProfilerService = true, ScriptRegistrationService = true, ScriptService = true,
	Selection = true, SelectionHighlightManager = true, SerializationService = true, ServerScriptService = true, ServerStorage = true,
	ServiceVisibilityService = true, SessionCheckService = true, SessionService = true, SharedTableRegistry = true, SlimAnimationReplicationService = true,
	SlimContentProvider = true, SlimDebugSettings = true, SlimReplicationService = true, SlimService = true, SmoothVoxelsUpgraderService = true,
	SnippetService = true, SocialService = true, SolidModelContentProvider = true, SoundService = true, SoundShimService = true,
	SpawnerService = true, StartPageService = true, StarterGui = true, StarterPack = true, StarterPlayer = true, StartupMessageService = true,
	Stats = true, StopWatchReporter = true, Studio = true, StudioAssetService = true, StudioCameraService = true, StudioCaptureService = true,
	StudioData = true, StudioDeviceEmulatorService = true, StudioDeviceSimulatorService = true, StudioPublishService = true,
	StudioScriptDebugEventListener = true, StudioSdkService = true, StudioService = true, StudioTestService = true, StudioUserService = true,
	StudioWidgetsService = true, StylingService = true, SystemThemeService = true, TaskScheduler = true, TeamCreateData = true,
	TeamCreatePublishService = true, TeamCreateService = true, Teams = true, TelemetryService = true, TeleportService = true,
	TemporaryCageMeshProvider = true, TemporaryScriptService = true, TestService = true, TextBoxService = true, TextChatService = true,
	TextService = true, TextureGenerationService = true, ThirdPartyUserService = true, TimerService = true, ToastNotificationService = true,
	TouchInputService = true, TraceRouteService = true, TracerService = true, TutorialService = true, TweenService = true,
	UGCAvatarService = true, UGCValidationService = true, UIDragDetectorService = true, UniqueIdLookupService = true,
	UnvalidatedAssetService = true, UserGameSettings = true, UserInputService = true, UserService = true, UserStorageService = true,
	VRService = true, VRStatusService = true, VersionControlService = true, VideoCaptureService = true, VideoScreenCaptureService = true,
	VideoService = true, VirtualInputManager = true, VirtualUser = true, VisibilityCheckDispatcher = true, Visit = true,
	VisualizationModeService = true, VoiceChatInternal = true, VoiceChatService = true, WebSocketService = true, WebViewService = true,
	Workspace = true, WrapDeformMeshProvider = true,
}

local function Lz4Decompress(Src, UncompSize, MaxOut)
	local In = BufFromString(Src)
	local SLen = #Src
	local Out = BufCreate(UncompSize)
	local Si, Oi = 0, 0
	while Si < SLen do
		local Tok = ReadU8(In, Si)
		Si += 1
		local Ll = Rsh(Tok, 4)
		if Ll == 15 then
			local E
			repeat
				E = Si < SLen and ReadU8(In, Si) or 0
				Si += 1
				Ll += E
			until E ~= 255
		end
		if Ll > 0 then
			BufCopy(Out, Oi, In, Si, Ll)
			Oi += Ll
			Si += Ll
		end
		if Si >= SLen then
			break
		end
		local B0 = ReadU8(In, Si)
		local B1 = Si + 1 < SLen and ReadU8(In, Si + 1) or 0
		Si += 2
		local Offset = B0 + B1 * 256
		if Offset == 0 then
			break
		end
		local Ml = BAnd(Tok, 15) + 4
		if BAnd(Tok, 15) == 15 then
			local E
			repeat
				E = Si < SLen and ReadU8(In, Si) or 0
				Si += 1
				Ml += E
			until E ~= 255
		end
		local Ms = Oi - Offset
		if Offset >= Ml and Ms >= 0 then
			BufCopy(Out, Oi, Out, Ms, Ml)
			Oi += Ml
		elseif Ms >= 0 then
			local Remaining = Ml
			while Remaining > 0 do
				local Chunk = MMin(Remaining, Oi - Ms)
				BufCopy(Out, Oi, Out, Ms, Chunk)
				Oi += Chunk
				Remaining -= Chunk
			end
		else
			for _ = 1, Ml do
				WriteU8(Out, Oi, Ms >= 0 and ReadU8(Out, Ms) or 0)
				Oi += 1
				Ms += 1
			end
		end
		if MaxOut and Oi >= MaxOut then
			break
		end
	end
	return BufReadString(Out, 0, Oi)
end

local function Lz4Compress(Src, Acceleration)
	local N = #Src
	local Source = BufFromString(Src)
	local Out = BufCreate(MCeil(N * (1 + 1 / 255)) + 16)
	local Oc = 0
	local Anchor = 0
	if N >= 13 then
		local Ht = {}
		local StepInit = LSh(Acceleration or 1, 6)
		local StepAndMiss = StepInit
		local Pos = 0
		while Pos < N - 12 do
			local Word = ReadU32(Source, Pos)
			local HashLo = BAnd(BAnd(Word, 0xFFFF) * 2654435761, 0xFFFFFFFF)
			local HashHi = BAnd(Rsh(Word, 16) * 2654435761, 0xFFFF)
			local H = Rsh(BAnd(HashLo + LSh(HashHi, 16), 0xFFFFFFFF), 16)
			local MatchPos = Ht[H]
			Ht[H] = Pos
			if not MatchPos or Pos - MatchPos > 65535 or ReadU32(Source, MatchPos) ~= Word then
				Pos += Rsh(StepAndMiss, 6)
				StepAndMiss += 1
				continue
			end
			StepAndMiss = StepInit
			local Ll = Pos - Anchor
			local Offset = Pos - MatchPos
			while Ll > 0 and MatchPos > 0 and ReadU8(Source, Pos - 1) == ReadU8(Source, MatchPos - 1) do
				Ll -= 1
				Pos -= 1
				MatchPos -= 1
			end
			Pos += 4
			MatchPos += 4
			local Ml = Pos
			local Limit = N - 5
			while
				Pos + 8 <= Limit
				and ReadU32(Source, Pos) == ReadU32(Source, MatchPos)
				and ReadU32(Source, Pos + 4) == ReadU32(Source, MatchPos + 4)
			do
				Pos += 8
				MatchPos += 8
			end
			while Pos < Limit and ReadU8(Source, Pos) == ReadU8(Source, MatchPos) do
				Pos += 1
				MatchPos += 1
			end
			Ml = Pos - Ml
			WriteU8(Out, Oc, MMin(Ll, 15) * 16 + MMin(Ml, 15))
			Oc += 1
			local R = Ll - 15
			while R >= 255 do
				WriteU8(Out, Oc, 255)
				Oc += 1
				R -= 255
			end
			if R >= 0 then
				WriteU8(Out, Oc, R)
				Oc += 1
			end
			BufCopy(Out, Oc, Source, Anchor, Ll)
			Oc += Ll
			WriteU8(Out, Oc, Offset % 256)
			WriteU8(Out, Oc + 1, MFloor(Offset / 256))
			Oc += 2
			R = Ml - 15
			while R >= 255 do
				WriteU8(Out, Oc, 255)
				Oc += 1
				R -= 255
			end
			if R >= 0 then
				WriteU8(Out, Oc, R)
				Oc += 1
			end
			Anchor = Pos
		end
	end
	local Ll = N - Anchor
	WriteU8(Out, Oc, MMin(Ll, 15) * 16)
	Oc += 1
	local R = Ll - 15
	while R >= 255 do
		WriteU8(Out, Oc, 255)
		Oc += 1
		R -= 255
	end
	if R >= 0 then
		WriteU8(Out, Oc, R)
		Oc += 1
	end
	BufCopy(Out, Oc, Source, Anchor, Ll)
	Oc += Ll
	return BufReadString(Out, 0, Oc)
end

local ZstdMagic = "\x28\xb5\x2f\xfd"

local function ZstdDecompress(Src)
	return buffer.tostring(EncodingService:DecompressBuffer(BufFromString(Src), Enum.CompressionAlgorithm.Zstd))
end

local function ZstdCompress(Src, CompressionLevel)
	local Buf = BufFromString(Src)
	if CompressionLevel then
		return buffer.tostring(EncodingService:CompressBuffer(Buf, Enum.CompressionAlgorithm.Zstd, CompressionLevel))
	end
	local Encoded = HttpService:JSONEncode(Buf)
	local ZBase64 = Encoded:match('"zbase64":"(.-)"')
	if ZBase64 then
		return Base64Decode(ZBase64)
	end
	return buffer.tostring(EncodingService:CompressBuffer(Buf, Enum.CompressionAlgorithm.Zstd, 3))
end

local function ZzDec(V)
	return BAnd(V, 1) == 0 and Rsh(V, 1) or -(Rsh(V, 1) + 1)
end

local function ZzEnc(V)
	return V >= 0 and V * 2 or -V * 2 - 1
end

local Scratch = BufCreate(8)

local function ColsU32(Buf, Off, N)
	local Out = TCreate(N)
	local N2, N3 = N * 2, N * 3
	for I = 1, N do
		local P = Off + I - 1
		Out[I] = ReadU8(Buf, P) * 0x1000000 + ReadU8(Buf, P + N) * 0x10000 + ReadU8(Buf, P + N2) * 0x100 + ReadU8(Buf, P + N3)
	end
	return Out
end

local function ColsI32(Buf, Off, N)
	local Out = TCreate(N)
	local N2, N3 = N * 2, N * 3
	for I = 1, N do
		local P = Off + I - 1
		Out[I] = ZzDec(ReadU8(Buf, P) * 0x1000000 + ReadU8(Buf, P + N) * 0x10000 + ReadU8(Buf, P + N2) * 0x100 + ReadU8(Buf, P + N3))
	end
	return Out
end

local function ColsRef(Buf, Off, N)
	local Out = TCreate(N)
	local N2, N3 = N * 2, N * 3
	local Acc = 0
	for I = 1, N do
		local P = Off + I - 1
		Acc += ZzDec(ReadU8(Buf, P) * 0x1000000 + ReadU8(Buf, P + N) * 0x10000 + ReadU8(Buf, P + N2) * 0x100 + ReadU8(Buf, P + N3))
		Out[I] = Acc
	end
	return Out
end

local function ColsF32(Buf, Off, N)
	local Out = TCreate(N)
	local N2, N3 = N * 2, N * 3
	for I = 1, N do
		local P = Off + I - 1
		local Raw = ReadU8(Buf, P) * 0x1000000 + ReadU8(Buf, P + N) * 0x10000 + ReadU8(Buf, P + N2) * 0x100 + ReadU8(Buf, P + N3)
		WriteU32(Scratch, 0, BOr(Rsh(Raw, 1), LSh(BAnd(Raw, 1), 31)))
		Out[I] = ReadF32(Scratch, 0)
	end
	return Out
end

local function DeinterleaveU32(Data, N)
	return ColsU32(BufFromString(Data), 0, N)
end

local function DeinterleaveI32(Data, N)
	return ColsI32(BufFromString(Data), 0, N)
end

local function DeinterleaveRef(Data, N)
	return ColsRef(BufFromString(Data), 0, N)
end

local function DeinterleaveF32(Data, N)
	return ColsF32(BufFromString(Data), 0, N)
end

local function InterleaveU32(Vals)
	local N = #Vals
	local N2, N3 = N * 2, N * 3
	local Buf = BufCreate(N * 4)
	for I = 1, N do
		local R = (Vals[I] or 0) % 0x100000000
		local J = I - 1
		WriteU8(Buf, J, Rsh(R, 24))
		WriteU8(Buf, N + J, BAnd(Rsh(R, 16), 255))
		WriteU8(Buf, N2 + J, BAnd(Rsh(R, 8), 255))
		WriteU8(Buf, N3 + J, BAnd(R, 255))
	end
	return BufToString(Buf)
end

local function InterleaveI32(Vals)
	local N = #Vals
	local N2, N3 = N * 2, N * 3
	local Buf = BufCreate(N * 4)
	for I = 1, N do
		local R = ZzEnc(Vals[I]) % 0x100000000
		local J = I - 1
		WriteU8(Buf, J, Rsh(R, 24))
		WriteU8(Buf, N + J, BAnd(Rsh(R, 16), 255))
		WriteU8(Buf, N2 + J, BAnd(Rsh(R, 8), 255))
		WriteU8(Buf, N3 + J, BAnd(R, 255))
	end
	return BufToString(Buf)
end

local function InterleaveRef(Refs)
	local N = #Refs
	local Deltas = TCreate(N)
	local Prev = 0
	for I = 1, N do
		local V = Refs[I]
		Deltas[I] = V - Prev
		Prev = V
	end
	return InterleaveI32(Deltas)
end

local function InterleaveF32(Vals)
	local N = #Vals
	local N2, N3 = N * 2, N * 3
	local Buf = BufCreate(N * 4)
	for I = 1, N do
		WriteF32(Scratch, 0, Vals[I])
		local Bits = ReadU32(Scratch, 0)
		local Raw = BOr(LSh(Bits, 1), Rsh(Bits, 31)) % 0x100000000
		local J = I - 1
		WriteU8(Buf, J, Rsh(Raw, 24))
		WriteU8(Buf, N + J, BAnd(Rsh(Raw, 16), 255))
		WriteU8(Buf, N2 + J, BAnd(Rsh(Raw, 8), 255))
		WriteU8(Buf, N3 + J, BAnd(Raw, 255))
	end
	return BufToString(Buf)
end

local function ReadStrings(Data, N)
	local Buf = BufFromString(Data)
	local Out = TCreate(N)
	local P = 0
	for I = 1, N do
		local Len = ReadU32(Buf, P)
		Out[I] = BufReadString(Buf, P + 4, Len)
		P += 4 + Len
	end
	return Out
end

local function WriteStrings(Vals)
	local N = #Vals
	local Total = N * 4
	for I = 1, N do
		Total += #(Vals[I] or "")
	end
	local Buf = BufCreate(Total)
	local P = 0
	for I = 1, N do
		local V = Vals[I] or ""
		local Len = #V
		WriteU32(Buf, P, Len)
		if Len > 0 then
			BufWriteString(Buf, P + 4, V)
		end
		P += 4 + Len
	end
	return BufToString(Buf)
end

local function ReadBytes(Data, N)
	local Buf = BufFromString(Data)
	local Out = TCreate(N)
	for I = 1, N do
		Out[I] = ReadU8(Buf, I - 1)
	end
	return Out
end

local function WriteBytes(Vals)
	local N = #Vals
	local Buf = BufCreate(N)
	for I = 1, N do
		WriteU8(Buf, I - 1, (Vals[I] or 0) % 256)
	end
	return BufToString(Buf)
end

local CFIdentity = {1, 0, 0, 0, 1, 0, 0, 0, 1}
local CFSpecial = {
	[0x02] = {1, 0, 0, 0, 1, 0, 0, 0, 1},
	[0x03] = {1, 0, 0, 0, 0, -1, 0, 1, 0},
	[0x05] = {1, 0, 0, 0, -1, 0, 0, 0, -1},
	[0x06] = {1, 0, 0, 0, 0, 1, 0, -1, 0},
	[0x07] = {0, 1, 0, 1, 0, 0, 0, 0, -1},
	[0x09] = {0, 0, 1, 1, 0, 0, 0, 1, 0},
	[0x0A] = {0, -1, 0, 1, 0, 0, 0, 0, 1},
	[0x0C] = {0, 0, -1, 1, 0, 0, 0, -1, 0},
	[0x0D] = {0, 1, 0, 0, 0, 1, 1, 0, 0},
	[0x0E] = {0, 0, -1, 0, 1, 0, 1, 0, 0},
	[0x10] = {0, -1, 0, 0, 0, -1, 1, 0, 0},
	[0x11] = {0, 0, 1, 0, -1, 0, 1, 0, 0},
	[0x14] = {-1, 0, 0, 0, 1, 0, 0, 0, -1},
	[0x15] = {-1, 0, 0, 0, 0, 1, 0, 1, 0},
	[0x17] = {-1, 0, 0, 0, -1, 0, 0, 0, 1},
	[0x18] = {-1, 0, 0, 0, 0, -1, 0, -1, 0},
	[0x19] = {0, 1, 0, -1, 0, 0, 0, 0, 1},
	[0x1B] = {0, 0, -1, -1, 0, 0, 0, 1, 0},
	[0x1C] = {0, -1, 0, -1, 0, 0, 0, 0, -1},
	[0x1E] = {0, 0, 1, -1, 0, 0, 0, -1, 0},
	[0x1F] = {0, 1, 0, 0, 0, -1, -1, 0, 0},
	[0x20] = {0, 0, 1, 0, 1, 0, -1, 0, 0},
	[0x22] = {0, -1, 0, 0, 0, 1, -1, 0, 0},
	[0x23] = {0, 0, -1, 0, -1, 0, -1, 0, 0},
}

local CFSpecialLookup = {}
for Id, R in Pairs(CFSpecial) do
	local Key = 0
	for I = 1, 9 do
		Key = Key * 3 + R[I] + 1
	end
	CFSpecialLookup[Key] = Id
end

local function FindCFSpecial(R)
	local Key = 0
	for I = 1, 9 do
		local V = R[I] or 0
		local Ri = MFloor(V + 0.5)
		if V ~= Ri or Ri < -1 or Ri > 1 then
			return nil
		end
		Key = Key * 3 + Ri + 1
	end
	return CFSpecialLookup[Key]
end

local function XmlUnescape(S)
	S = S:gsub("&#[xX](%x+);", function(H)
		local Ok, C = PCall(utf8.char, ToNumber(H, 16))
		return Ok and C or ""
	end)
	S = S:gsub("&#(%d+);", function(D)
		local Ok, C = PCall(utf8.char, ToNumber(D))
		return Ok and C or ""
	end)
	S = S:gsub("&lt;", "<"):gsub("&gt;", ">"):gsub("&quot;", '"'):gsub("&apos;", "'"):gsub("&amp;", "&")
	return S
end

local function XmlEscape(S)
	S = ToString(S)
	if not SFind(S, "[&<>]") then
		return S
	end
	return (S:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function SafeF(V)
	if Type(V) ~= "number" or V ~= V or MAbs(V) == Huge then
		return "0"
	end
	return SFmt("%.9g", V)
end

local function PackRotation(R)
	return SPack("<Bfffffffff", 0, R[1] or 0, R[2] or 0, R[3] or 0, R[4] or 0, R[5] or 0, R[6] or 0, R[7] or 0, R[8] or 0, R[9] or 0)
end

local function CFrameXml(V)
	local R = V.R or CFIdentity
	return "<X>" .. SafeF(V.X) .. "</X><Y>" .. SafeF(V.Y) .. "</Y><Z>" .. SafeF(V.Z) .. "</Z>"
		.. "<R00>" .. SafeF(R[1]) .. "</R00><R01>" .. SafeF(R[2]) .. "</R01><R02>" .. SafeF(R[3]) .. "</R02>"
		.. "<R10>" .. SafeF(R[4]) .. "</R10><R11>" .. SafeF(R[5]) .. "</R11><R12>" .. SafeF(R[6]) .. "</R12>"
		.. "<R20>" .. SafeF(R[7]) .. "</R20><R21>" .. SafeF(R[8]) .. "</R21><R22>" .. SafeF(R[9]) .. "</R22>"
end

local PropType = {}

PropType[0x01] = {
	Name = "String",
	ReadBin = ReadStrings,
	WriteBin = WriteStrings,
	XmlTag = "string",
	ReadXml = function(S)
		return S
	end,
	WriteXml = function(V)
		return ToString(V)
	end,
}

PropType[0x02] = {
	Name = "Bool",
	ReadBin = function(Data, N)
		local Buf = BufFromString(Data)
		local Out = TCreate(N)
		for I = 1, N do
			Out[I] = ReadU8(Buf, I - 1) ~= 0
		end
		return Out
	end,
	WriteBin = function(Vals)
		local N = #Vals
		local Buf = BufCreate(N)
		for I = 1, N do
			if Vals[I] then
				WriteU8(Buf, I - 1, 1)
			end
		end
		return BufToString(Buf)
	end,
	XmlTag = "bool",
	ReadXml = function(S)
		return S == "true"
	end,
	WriteXml = function(V)
		return V and "true" or "false"
	end,
}

PropType[0x03] = {
	Name = "Int",
	ReadBin = DeinterleaveI32,
	WriteBin = InterleaveI32,
	XmlTag = "int",
	ReadXml = function(S)
		return ToNumber(S) or 0
	end,
	WriteXml = function(V)
		return ToString(MFloor(V or 0))
	end,
}

PropType[0x04] = {
	Name = "Float",
	ReadBin = DeinterleaveF32,
	WriteBin = InterleaveF32,
	XmlTag = "float",
	ReadXml = function(S)
		return ToNumber(S) or 0
	end,
	WriteXml = function(V)
		return SafeF(V)
	end,
}

PropType[0x05] = {
	Name = "Double",
	ReadBin = function(Data, N)
		local Out = TCreate(N)
		local P = 1
		for I = 1, N do
			Out[I], P = SUnpack("<d", Data, P)
		end
		return Out
	end,
	WriteBin = function(Vals)
		local N = #Vals
		local Parts = TCreate(N)
		for I = 1, N do
			Parts[I] = SPack("<d", Vals[I])
		end
		return TConcat(Parts)
	end,
	XmlTag = "double",
	ReadXml = function(S)
		return ToNumber(S) or 0
	end,
	WriteXml = function(V)
		return SFmt("%.17g", V)
	end,
}

PropType[0x06] = {
	Name = "UDim",
	ReadBin = function(Data, N)
		local Buf = BufFromString(Data)
		local Sc = ColsF32(Buf, 0, N)
		local Of = ColsI32(Buf, N * 4, N)
		local Out = TCreate(N)
		for I = 1, N do
			Out[I] = {Scale = Sc[I], Offset = Of[I]}
		end
		return Out
	end,
	WriteBin = function(Vals)
		local N = #Vals
		local Sc = TCreate(N)
		local Of = TCreate(N)
		for I = 1, N do
			Sc[I] = Vals[I].Scale
			Of[I] = Vals[I].Offset
		end
		return InterleaveF32(Sc) .. InterleaveI32(Of)
	end,
	XmlTag = "UDim",
	ReadXml = function(_, Sub)
		return {Scale = ToNumber(Sub.S or "0"), Offset = ToNumber(Sub.O or "0")}
	end,
	WriteXml = function(V)
		return SFmt("<S>%g</S><O>%d</O>", V.Scale, V.Offset)
	end,
}

PropType[0x07] = {
	Name = "UDim2",
	ReadBin = function(Data, N)
		local Buf = BufFromString(Data)
		local Xs = ColsF32(Buf, 0, N)
		local Ys = ColsF32(Buf, N * 4, N)
		local Xo = ColsI32(Buf, N * 8, N)
		local Yo = ColsI32(Buf, N * 12, N)
		local Out = TCreate(N)
		for I = 1, N do
			Out[I] = {XScale = Xs[I], YScale = Ys[I], XOffset = Xo[I], YOffset = Yo[I]}
		end
		return Out
	end,
	WriteBin = function(Vals)
		local N = #Vals
		local Xs, Ys, Xo, Yo = TCreate(N), TCreate(N), TCreate(N), TCreate(N)
		for I = 1, N do
			local V = Vals[I]
			Xs[I] = V.XScale
			Ys[I] = V.YScale
			Xo[I] = V.XOffset
			Yo[I] = V.YOffset
		end
		return InterleaveF32(Xs) .. InterleaveF32(Ys) .. InterleaveI32(Xo) .. InterleaveI32(Yo)
	end,
	XmlTag = "UDim2",
	ReadXml = function(_, Sub)
		return {
			XScale = ToNumber(Sub.XS or "0"),
			XOffset = ToNumber(Sub.XO or "0"),
			YScale = ToNumber(Sub.YS or "0"),
			YOffset = ToNumber(Sub.YO or "0"),
		}
	end,
	WriteXml = function(V)
		return SFmt("<XS>%g</XS><XO>%d</XO><YS>%g</YS><YO>%d</YO>", V.XScale, V.XOffset, V.YScale, V.YOffset)
	end,
}

PropType[0x08] = {
	Name = "Ray",
	ReadBin = function(Data, N)
		local Out = TCreate(N)
		local P = 1
		for I = 1, N do
			local Ox, Oy, Oz, Dx, Dy, Dz, Np = SUnpack("<ffffff", Data, P)
			P = Np
			Out[I] = {Ox = Ox, Oy = Oy, Oz = Oz, Dx = Dx, Dy = Dy, Dz = Dz}
		end
		return Out
	end,
	WriteBin = function(Vals)
		local N = #Vals
		local Parts = TCreate(N)
		for I = 1, N do
			local V = Vals[I]
			Parts[I] = SPack("<ffffff", V.Ox, V.Oy, V.Oz, V.Dx, V.Dy, V.Dz)
		end
		return TConcat(Parts)
	end,
	XmlTag = "Ray",
	ReadXml = function(_, Sub)
		local O = Type(Sub.origin) == "table" and Sub.origin or {}
		local D = Type(Sub.direction) == "table" and Sub.direction or {}
		return {
			Ox = ToNumber(O.X or "0"),
			Oy = ToNumber(O.Y or "0"),
			Oz = ToNumber(O.Z or "0"),
			Dx = ToNumber(D.X or "0"),
			Dy = ToNumber(D.Y or "0"),
			Dz = ToNumber(D.Z or "0"),
		}
	end,
	WriteXml = function(V)
		return SFmt("<origin><X>%g</X><Y>%g</Y><Z>%g</Z></origin><direction><X>%g</X><Y>%g</Y><Z>%g</Z></direction>", V.Ox, V.Oy, V.Oz, V.Dx, V.Dy, V.Dz)
	end,
}

PropType[0x09] = {
	Name = "Faces",
	ReadBin = ReadBytes,
	WriteBin = WriteBytes,
	XmlTag = "Faces",
	ReadXml = function(_, Sub)
		local V = 0
		if Sub.Right == "true" then
			V += 1
		end
		if Sub.Top == "true" then
			V += 2
		end
		if Sub.Back == "true" then
			V += 4
		end
		if Sub.Left == "true" then
			V += 8
		end
		if Sub.Bottom == "true" then
			V += 16
		end
		if Sub.Front == "true" then
			V += 32
		end
		return V
	end,
	WriteXml = function(V)
		local function Flag(Mask)
			return BAnd(V, Mask) ~= 0 and "true" or "false"
		end
		return SFmt("<Right>%s</Right><Top>%s</Top><Back>%s</Back><Left>%s</Left><Bottom>%s</Bottom><Front>%s</Front>", Flag(1), Flag(2), Flag(4), Flag(8), Flag(16), Flag(32))
	end,
}

PropType[0x0A] = {
	Name = "Axes",
	ReadBin = ReadBytes,
	WriteBin = WriteBytes,
	XmlTag = "Axes",
	ReadXml = function(_, Sub)
		local V = 0
		if Sub.X == "true" then
			V += 4
		end
		if Sub.Y == "true" then
			V += 2
		end
		if Sub.Z == "true" then
			V += 1
		end
		return V
	end,
	WriteXml = function(V)
		local function Flag(Mask)
			return BAnd(V, Mask) ~= 0 and "true" or "false"
		end
		return SFmt("<X>%s</X><Y>%s</Y><Z>%s</Z>", Flag(4), Flag(2), Flag(1))
	end,
}

PropType[0x0B] = {
	Name = "BrickColor",
	ReadBin = DeinterleaveU32,
	WriteBin = InterleaveU32,
	XmlTag = "BrickColor",
	ReadXml = function(S)
		return ToNumber(S) or 0
	end,
	WriteXml = function(V)
		return ToString(MFloor(V or 0))
	end,
}

PropType[0x0C] = {
	Name = "Color3",
	ReadBin = function(Data, N)
		local Buf = BufFromString(Data)
		local Rs = ColsF32(Buf, 0, N)
		local Gs = ColsF32(Buf, N * 4, N)
		local Bs = ColsF32(Buf, N * 8, N)
		local Out = TCreate(N)
		for I = 1, N do
			Out[I] = {R = Rs[I], G = Gs[I], B = Bs[I]}
		end
		return Out
	end,
	WriteBin = function(Vals)
		local N = #Vals
		local Rs, Gs, Bs = TCreate(N), TCreate(N), TCreate(N)
		for I = 1, N do
			local V = Vals[I]
			Rs[I] = V.R
			Gs[I] = V.G
			Bs[I] = V.B
		end
		return InterleaveF32(Rs) .. InterleaveF32(Gs) .. InterleaveF32(Bs)
	end,
	XmlTag = "Color3",
	ReadXml = function(S, Sub)
		if Sub and Sub.R then
			return {R = ToNumber(Sub.R or "0"), G = ToNumber(Sub.G or "0"), B = ToNumber(Sub.B or "0")}
		end
		local Packed = ToNumber(S) or 0
		return {R = BAnd(Rsh(Packed, 16), 0xFF) / 255, G = BAnd(Rsh(Packed, 8), 0xFF) / 255, B = BAnd(Packed, 0xFF) / 255}
	end,
	WriteXml = function(V)
		return SFmt("<R>%.9g</R><G>%.9g</G><B>%.9g</B>", V.R, V.G, V.B)
	end,
}

PropType[0x0D] = {
	Name = "Vector2",
	ReadBin = function(Data, N)
		local Buf = BufFromString(Data)
		local Xs = ColsF32(Buf, 0, N)
		local Ys = ColsF32(Buf, N * 4, N)
		local Out = TCreate(N)
		for I = 1, N do
			Out[I] = {X = Xs[I], Y = Ys[I]}
		end
		return Out
	end,
	WriteBin = function(Vals)
		local N = #Vals
		local Xs, Ys = TCreate(N), TCreate(N)
		for I = 1, N do
			Xs[I] = Vals[I].X
			Ys[I] = Vals[I].Y
		end
		return InterleaveF32(Xs) .. InterleaveF32(Ys)
	end,
	XmlTag = "Vector2",
	ReadXml = function(_, Sub)
		return {X = ToNumber(Sub.X or "0"), Y = ToNumber(Sub.Y or "0")}
	end,
	WriteXml = function(V)
		return SFmt("<X>%.9g</X><Y>%.9g</Y>", V.X, V.Y)
	end,
}

PropType[0x0E] = {
	Name = "Vector3",
	ReadBin = function(Data, N)
		local Buf = BufFromString(Data)
		local Xs = ColsF32(Buf, 0, N)
		local Ys = ColsF32(Buf, N * 4, N)
		local Zs = ColsF32(Buf, N * 8, N)
		local Out = TCreate(N)
		for I = 1, N do
			Out[I] = {X = Xs[I], Y = Ys[I], Z = Zs[I]}
		end
		return Out
	end,
	WriteBin = function(Vals)
		local N = #Vals
		local Xs, Ys, Zs = TCreate(N), TCreate(N), TCreate(N)
		for I = 1, N do
			local V = Vals[I]
			Xs[I] = V.X
			Ys[I] = V.Y
			Zs[I] = V.Z
		end
		return InterleaveF32(Xs) .. InterleaveF32(Ys) .. InterleaveF32(Zs)
	end,
	XmlTag = "Vector3",
	ReadXml = function(_, Sub)
		return {X = ToNumber(Sub.X or "0"), Y = ToNumber(Sub.Y or "0"), Z = ToNumber(Sub.Z or "0")}
	end,
	WriteXml = function(V)
		return "<X>" .. SafeF(V.X) .. "</X><Y>" .. SafeF(V.Y) .. "</Y><Z>" .. SafeF(V.Z) .. "</Z>"
	end,
}

PropType[0x10] = {
	Name = "CFrame",
	ReadBin = function(Data, N)
		local Buf = BufFromString(Data)
		local P = 1
		local Rotations = TCreate(N)
		for I = 1, N do
			local Spec = ReadU8(Buf, P - 1)
			P += 1
			if Spec == 0 then
				local R1, R2, R3, R4, R5, R6, R7, R8, R9, Np = SUnpack("<fffffffff", Data, P)
				Rotations[I] = {R1, R2, R3, R4, R5, R6, R7, R8, R9}
				P = Np
			else
				Rotations[I] = CFSpecial[Spec] or CFIdentity
			end
		end
		local Xs = ColsF32(Buf, P - 1, N)
		local Ys = ColsF32(Buf, P - 1 + N * 4, N)
		local Zs = ColsF32(Buf, P - 1 + N * 8, N)
		local Out = TCreate(N)
		for I = 1, N do
			Out[I] = {R = Rotations[I], X = Xs[I], Y = Ys[I], Z = Zs[I]}
		end
		return Out
	end,
	WriteBin = function(Vals)
		local N = #Vals
		local PerInst = TCreate(N)
		local Xs, Ys, Zs = TCreate(N), TCreate(N), TCreate(N)
		for I = 1, N do
			local V = Vals[I]
			local R = V.R or CFIdentity
			local SpecId = FindCFSpecial(R)
			PerInst[I] = SpecId and Chr[SpecId] or PackRotation(R)
			Xs[I] = V.X or 0
			Ys[I] = V.Y or 0
			Zs[I] = V.Z or 0
		end
		return TConcat(PerInst) .. InterleaveF32(Xs) .. InterleaveF32(Ys) .. InterleaveF32(Zs)
	end,
	XmlTag = "CoordinateFrame",
	ReadXml = function(_, Sub)
		return {
			X = ToNumber(Sub.X or "0"),
			Y = ToNumber(Sub.Y or "0"),
			Z = ToNumber(Sub.Z or "0"),
			R = {
				ToNumber(Sub.R00 or "1"), ToNumber(Sub.R01 or "0"), ToNumber(Sub.R02 or "0"),
				ToNumber(Sub.R10 or "0"), ToNumber(Sub.R11 or "1"), ToNumber(Sub.R12 or "0"),
				ToNumber(Sub.R20 or "0"), ToNumber(Sub.R21 or "0"), ToNumber(Sub.R22 or "1"),
			},
		}
	end,
	WriteXml = function(V)
		return CFrameXml(V)
	end,
}

PropType[0x12] = {
	Name = "Enum",
	ReadBin = DeinterleaveU32,
	WriteBin = InterleaveU32,
	XmlTag = "token",
	ReadXml = function(S)
		return ToNumber(S) or 0
	end,
	WriteXml = function(V)
		return ToString(MFloor(V or 0))
	end,
}

PropType[0x13] = {
	Name = "Referent",
	ReadBin = DeinterleaveRef,
	WriteBin = InterleaveRef,
	XmlTag = "Ref",
	ReadXml = function(S)
		if not S or S == "null" or S == "" then
			return -1
		end
		return ToNumber(S) or -1
	end,
	WriteXml = function(V)
		return (not V or V == -1 or V < 0) and "null" or (Converter.ReferentPrefix .. ToString(V))
	end,
}

PropType[0x14] = {
	Name = "Vector3int16",
	ReadBin = function(Data, N)
		local Out = TCreate(N)
		local P = 1
		for I = 1, N do
			local X, Y, Z, Np = SUnpack("<i2i2i2", Data, P)
			P = Np
			Out[I] = {X = X, Y = Y, Z = Z}
		end
		return Out
	end,
	WriteBin = function(Vals)
		local N = #Vals
		local Parts = TCreate(N)
		for I = 1, N do
			local V = Vals[I]
			Parts[I] = SPack("<i2i2i2", V.X or 0, V.Y or 0, V.Z or 0)
		end
		return TConcat(Parts)
	end,
	XmlTag = "Vector3int16",
	ReadXml = function(_, Sub)
		return {X = ToNumber(Sub.X or "0"), Y = ToNumber(Sub.Y or "0"), Z = ToNumber(Sub.Z or "0")}
	end,
	WriteXml = function(V)
		return SFmt("<X>%d</X><Y>%d</Y><Z>%d</Z>", V.X, V.Y, V.Z)
	end,
}

PropType[0x15] = {
	Name = "NumberSequence",
	ReadBin = function(Data, N)
		local Out = TCreate(N)
		local P = 1
		for I = 1, N do
			local Count, Np = SUnpack("<I4", Data, P)
			P = Np
			local Kps = TCreate(Count)
			for J = 1, Count do
				local T, V, E, Np2 = SUnpack("<fff", Data, P)
				P = Np2
				Kps[J] = {T = T, V = V, E = E}
			end
			Out[I] = Kps
		end
		return Out
	end,
	WriteBin = function(Vals)
		local Nv = #Vals
		local Pc = 0
		local Parts = TCreate(Nv * 4)
		for I = 1, Nv do
			local Kps = Vals[I]
			local Nk = #Kps
			Pc += 1
			Parts[Pc] = SPack("<I4", Nk)
			for J = 1, Nk do
				local Kp = Kps[J]
				Pc += 1
				Parts[Pc] = SPack("<fff", Kp.T, Kp.V, Kp.E)
			end
		end
		return TConcat(Parts)
	end,
	XmlTag = "NumberSequence",
	ReadXml = function(S)
		local Kps = {}
		local Kc = 0
		for T, V, E in (S .. " "):gmatch("(%S+)%s+(%S+)%s+(%S+)%s+") do
			Kc += 1
			Kps[Kc] = {T = ToNumber(T), V = ToNumber(V), E = ToNumber(E)}
		end
		return Kps
	end,
	WriteXml = function(V)
		local N = #V
		local Parts = TCreate(N)
		for I = 1, N do
			local Kp = V[I]
			Parts[I] = SFmt("%g %g %g ", Kp.T, Kp.V, Kp.E)
		end
		return TConcat(Parts)
	end,
}

PropType[0x16] = {
	Name = "ColorSequence",
	ReadBin = function(Data, N)
		local Out = TCreate(N)
		local P = 1
		for I = 1, N do
			local Count, Np = SUnpack("<I4", Data, P)
			P = Np
			local Kps = TCreate(Count)
			for J = 1, Count do
				local T, R, G, B, E, Np2 = SUnpack("<fffff", Data, P)
				P = Np2
				Kps[J] = {T = T, R = R, G = G, B = B, E = E}
			end
			Out[I] = Kps
		end
		return Out
	end,
	WriteBin = function(Vals)
		local Nv = #Vals
		local Pc = 0
		local Parts = TCreate(Nv * 4)
		for I = 1, Nv do
			local Kps = Vals[I]
			local Nk = #Kps
			Pc += 1
			Parts[Pc] = SPack("<I4", Nk)
			for J = 1, Nk do
				local Kp = Kps[J]
				Pc += 1
				Parts[Pc] = SPack("<fffff", Kp.T, Kp.R, Kp.G, Kp.B, Kp.E)
			end
		end
		return TConcat(Parts)
	end,
	XmlTag = "ColorSequence",
	ReadXml = function(S)
		local Kps = {}
		local Kc = 0
		for T, R, G, B, E in (S .. " "):gmatch("(%S+)%s+(%S+)%s+(%S+)%s+(%S+)%s+(%S+)%s+") do
			Kc += 1
			Kps[Kc] = {T = ToNumber(T), R = ToNumber(R), G = ToNumber(G), B = ToNumber(B), E = ToNumber(E)}
		end
		return Kps
	end,
	WriteXml = function(V)
		local N = #V
		local Parts = TCreate(N)
		for I = 1, N do
			local Kp = V[I]
			Parts[I] = SFmt("%g %g %g %g %g ", Kp.T, Kp.R, Kp.G, Kp.B, Kp.E)
		end
		return TConcat(Parts)
	end,
}

PropType[0x17] = {
	Name = "NumberRange",
	ReadBin = function(Data, N)
		local Out = TCreate(N)
		local P = 1
		for I = 1, N do
			local Mn, Mx, Np = SUnpack("<ff", Data, P)
			P = Np
			Out[I] = {Min = Mn, Max = Mx}
		end
		return Out
	end,
	WriteBin = function(Vals)
		local N = #Vals
		local Parts = TCreate(N)
		for I = 1, N do
			local V = Vals[I]
			Parts[I] = SPack("<ff", V.Min, V.Max)
		end
		return TConcat(Parts)
	end,
	XmlTag = "NumberRange",
	ReadXml = function(S)
		local A, B = S:match("(%S+)%s+(%S+)")
		return {Min = ToNumber(A or "0"), Max = ToNumber(B or "1")}
	end,
	WriteXml = function(V)
		return SFmt("%g %g ", V.Min, V.Max)
	end,
}

PropType[0x18] = {
	Name = "Rect",
	ReadBin = function(Data, N)
		local Buf = BufFromString(Data)
		local MnX = ColsF32(Buf, 0, N)
		local MnY = ColsF32(Buf, N * 4, N)
		local MxX = ColsF32(Buf, N * 8, N)
		local MxY = ColsF32(Buf, N * 12, N)
		local Out = TCreate(N)
		for I = 1, N do
			Out[I] = {MinX = MnX[I], MinY = MnY[I], MaxX = MxX[I], MaxY = MxY[I]}
		end
		return Out
	end,
	WriteBin = function(Vals)
		local N = #Vals
		local MnX, MnY, MxX, MxY = TCreate(N), TCreate(N), TCreate(N), TCreate(N)
		for I = 1, N do
			local V = Vals[I]
			MnX[I] = V.MinX
			MnY[I] = V.MinY
			MxX[I] = V.MaxX
			MxY[I] = V.MaxY
		end
		return InterleaveF32(MnX) .. InterleaveF32(MnY) .. InterleaveF32(MxX) .. InterleaveF32(MxY)
	end,
	XmlTag = "Rect2D",
	ReadXml = function(_, Sub)
		local Mn = Type(Sub.min) == "table" and Sub.min or {}
		local Mx = Type(Sub.max) == "table" and Sub.max or {}
		return {MinX = ToNumber(Mn.X or "0"), MinY = ToNumber(Mn.Y or "0"), MaxX = ToNumber(Mx.X or "0"), MaxY = ToNumber(Mx.Y or "0")}
	end,
	WriteXml = function(V)
		return SFmt("<min><X>%g</X><Y>%g</Y></min><max><X>%g</X><Y>%g</Y></max>", V.MinX, V.MinY, V.MaxX, V.MaxY)
	end,
}

PropType[0x19] = {
	Name = "PhysicalProperties",
	ReadBin = function(Data, N)
		local Out = TCreate(N)
		local P = 1
		for I = 1, N do
			local Flags = SByte(Data, P)
			P += 1
			local V = {Custom = BAnd(Flags, 1) ~= 0}
			if V.Custom then
				local D, F, E, Fw, Ew, Np = SUnpack("<fffff", Data, P)
				P = Np
				V.Density = D
				V.Friction = F
				V.Elasticity = E
				V.FrictionWeight = Fw
				V.ElasticityWeight = Ew
				if BAnd(Flags, 2) ~= 0 then
					local Ac, Np2 = SUnpack("<f", Data, P)
					P = Np2
					V.Acoustic = Ac
				end
			end
			Out[I] = V
		end
		return Out
	end,
	WriteBin = function(Vals)
		local N = #Vals
		local Parts = TCreate(N)
		for I = 1, N do
			local V = Vals[I]
			if V.Custom then
				Parts[I] = "\x03" .. SPack("<ffffff", V.Density, V.Friction, V.Elasticity, V.FrictionWeight, V.ElasticityWeight, V.Acoustic or 1)
			else
				Parts[I] = "\x02"
			end
		end
		return TConcat(Parts)
	end,
	XmlTag = "PhysicalProperties",
	ReadXml = function(_, Sub)
		local V = {Custom = Sub.CustomPhysics == "true", Acoustic = ToNumber(Sub.AcousticAbsorption)}
		if V.Custom then
			V.Density = ToNumber(Sub.Density or "0")
			V.Friction = ToNumber(Sub.Friction or "0")
			V.Elasticity = ToNumber(Sub.Elasticity or "0")
			V.FrictionWeight = ToNumber(Sub.FrictionWeight or "0")
			V.ElasticityWeight = ToNumber(Sub.ElasticityWeight or "0")
		end
		return V
	end,
	WriteXml = function(V)
		local S = "<CustomPhysics>" .. (V.Custom and "true" or "false") .. "</CustomPhysics>"
		if V.Custom then
			S ..= SFmt("<Density>%g</Density><Friction>%g</Friction><Elasticity>%g</Elasticity><FrictionWeight>%g</FrictionWeight><ElasticityWeight>%g</ElasticityWeight>", V.Density, V.Friction, V.Elasticity, V.FrictionWeight, V.ElasticityWeight)
		end
		if V.Acoustic then
			S ..= SFmt("<AcousticAbsorption>%g</AcousticAbsorption>", V.Acoustic)
		end
		return S
	end,
}

PropType[0x1A] = {
	Name = "Color3uint8",
	ReadBin = function(Data, N)
		local Buf = BufFromString(Data)
		local Out = TCreate(N)
		for I = 1, N do
			local J = I - 1
			Out[I] = {R = ReadU8(Buf, J), G = ReadU8(Buf, N + J), B = ReadU8(Buf, N * 2 + J)}
		end
		return Out
	end,
	WriteBin = function(Vals)
		local N = #Vals
		local Buf = BufCreate(N * 3)
		for I = 1, N do
			local V = Vals[I]
			local J = I - 1
			WriteU8(Buf, J, V.R % 256)
			WriteU8(Buf, N + J, V.G % 256)
			WriteU8(Buf, N * 2 + J, V.B % 256)
		end
		return BufToString(Buf)
	end,
	XmlTag = "Color3uint8",
	ReadXml = function(S, Sub)
		if Type(Sub) == "table" and Sub.R then
			return {R = ToNumber(Sub.R) or 0, G = ToNumber(Sub.G) or 0, B = ToNumber(Sub.B) or 0}
		end
		local P = ToNumber(S) or 0
		return {R = BAnd(Rsh(P, 16), 255), G = BAnd(Rsh(P, 8), 255), B = BAnd(P, 255)}
	end,
	WriteXml = function(V)
		return SFmt("%d", 4278190080 + V.R * 65536 + V.G * 256 + V.B)
	end,
}

PropType[0x1B] = {
	Name = "Int64",
	ReadBin = function(Data, N)
		local Buf = BufFromString(Data)
		local Out = TCreate(N)
		for I = 1, N do
			local J = I - 1
			local Hi = ReadU8(Buf, J) * 0x1000000
				+ ReadU8(Buf, N + J) * 0x10000
				+ ReadU8(Buf, N * 2 + J) * 0x100
				+ ReadU8(Buf, N * 3 + J)
			local Lo = ReadU8(Buf, N * 4 + J) * 0x1000000
				+ ReadU8(Buf, N * 5 + J) * 0x10000
				+ ReadU8(Buf, N * 6 + J) * 0x100
				+ ReadU8(Buf, N * 7 + J)
			local Combined = Hi * 0x100000000 + Lo
			if BAnd(Lo, 1) == 0 then
				Out[I] = MFloor(Combined / 2)
			else
				Out[I] = -MFloor((Combined + 1) / 2)
			end
		end
		return Out
	end,
	WriteBin = function(Vals)
		local N = #Vals
		local Buf = BufCreate(N * 8)
		for I = 1, N do
			local V = Vals[I]
			local Raw = V >= 0 and V * 2 or -V * 2 - 1
			local Lo = Raw % 0x100000000
			local Hi = MFloor(Raw / 0x100000000)
			local J = I - 1
			WriteU8(Buf, J, Rsh(Hi, 24) % 256)
			WriteU8(Buf, N + J, Rsh(Hi, 16) % 256)
			WriteU8(Buf, N * 2 + J, Rsh(Hi, 8) % 256)
			WriteU8(Buf, N * 3 + J, Hi % 256)
			WriteU8(Buf, N * 4 + J, Rsh(Lo, 24) % 256)
			WriteU8(Buf, N * 5 + J, Rsh(Lo, 16) % 256)
			WriteU8(Buf, N * 6 + J, Rsh(Lo, 8) % 256)
			WriteU8(Buf, N * 7 + J, Lo % 256)
		end
		return BufToString(Buf)
	end,
	XmlTag = "int64",
	ReadXml = function(S)
		return ToNumber(S) or 0
	end,
	WriteXml = function(V)
		return ToString(MFloor(V or 0))
	end,
}

PropType[0x1C] = {
	Name = "SharedString",
	ReadBin = DeinterleaveU32,
	WriteBin = InterleaveU32,
	XmlTag = "SharedString",
	ReadXml = function(S)
		return S or ""
	end,
	WriteXml = function(V)
		return V or ""
	end,
}

PropType[0x1E] = {
	Name = "OptionalCFrame",
	ReadBin = function(Data, N)
		local Buf = BufFromString(Data)
		local P = 2
		local Rots = TCreate(N)
		for I = 1, N do
			local S = ReadU8(Buf, P - 1) or 0
			P += 1
			if S == 0 then
				local R1, R2, R3, R4, R5, R6, R7, R8, R9, Np = SUnpack("<fffffffff", Data, P)
				Rots[I] = {R1, R2, R3, R4, R5, R6, R7, R8, R9}
				P = Np
			else
				Rots[I] = CFSpecial[S] or CFIdentity
			end
		end
		local Xs = ColsF32(Buf, P - 1, N)
		P += N * 4
		local Ys = ColsF32(Buf, P - 1, N)
		P += N * 4
		local Zs = ColsF32(Buf, P - 1, N)
		P += N * 4
		P += 1
		local Out = TCreate(N)
		for I = 1, N do
			Out[I] = (SByte(Data, P + I - 1) or 0) ~= 0 and {R = Rots[I], X = Xs[I], Y = Ys[I], Z = Zs[I]} or nil
		end
		return Out
	end,
	WriteBin = function(Vals)
		local N = #Vals
		local Bools = TCreate(N)
		local CfBytes = TCreate(N)
		local Xs, Ys, Zs = TCreate(N), TCreate(N), TCreate(N)
		for I = 1, N do
			local V = Vals[I]
			local Cf = V or {R = CFIdentity, X = 0, Y = 0, Z = 0}
			Bools[I] = Chr[V and 1 or 0]
			local R = Cf.R or CFIdentity
			local SpecId = FindCFSpecial(R)
			CfBytes[I] = SpecId and Chr[SpecId] or PackRotation(R)
			Xs[I] = Cf.X or 0
			Ys[I] = Cf.Y or 0
			Zs[I] = Cf.Z or 0
		end
		return "\x10" .. TConcat(CfBytes) .. InterleaveF32(Xs) .. InterleaveF32(Ys) .. InterleaveF32(Zs) .. "\x02" .. TConcat(Bools)
	end,
	XmlTag = "OptionalCoordinateFrame",
	ReadXml = function(_, Sub)
		if not Sub or not Sub.CFrame then
			return nil
		end
		local Cf = Sub.CFrame
		local function Get(Key)
			return ToNumber(Type(Cf) == "table" and Cf[Key] or nil) or 0
		end
		return {
			R = {Get("R00"), Get("R01"), Get("R02"), Get("R10"), Get("R11"), Get("R12"), Get("R20"), Get("R21"), Get("R22")},
			X = Get("X"),
			Y = Get("Y"),
			Z = Get("Z"),
		}
	end,
	WriteXml = function(V)
		if not V then
			return ""
		end
		return "<CFrame>" .. CFrameXml(V) .. "</CFrame>"
	end,
}

PropType[0x1E4] = {
	Name = "ProtectedString",
	ReadBin = ReadStrings,
	WriteBin = WriteStrings,
	XmlTag = "ProtectedString",
	ReadXml = function(S)
		return S or ""
	end,
	WriteXml = function(V)
		return ToString(V or "")
	end,
}

PropType[0x1D] = {
	Name = "Bytecode",
	ReadBin = ReadStrings,
	WriteBin = WriteStrings,
	XmlTag = "ProtectedString",
	ReadXml = PropType[0x1E4].ReadXml,
	WriteXml = PropType[0x1E4].WriteXml,
}

PropType[0x1F] = {
	Name = "UniqueId",
	ReadBin = function(Data, N)
		local Buf = BufFromString(Data)
		local Blob = BufCreate(16)
		local Out = TCreate(N)
		for I = 1, N do
			local J = I - 1
			for K = 0, 15 do
				WriteU8(Blob, K, ReadU8(Buf, K * N + J))
			end
			Out[I] = BufReadString(Blob, 0, 16)
		end
		return Out
	end,
	WriteBin = function(Vals)
		local N = #Vals
		local Null = SRep("\0", 16)
		local Buf = BufCreate(N * 16)
		for I = 1, N do
			local V = Vals[I] or Null
			local J = I - 1
			for K = 0, 15 do
				WriteU8(Buf, K * N + J, SByte(V, K + 1) or 0)
			end
		end
		return BufToString(Buf)
	end,
	XmlTag = "UniqueId",
	ReadXml = function(S)
		local Hex = (S or ""):gsub("%s", "")
		if #Hex == 0 then
			return SRep("\0", 16)
		end
		local Out = TCreate(16)
		for I = 1, 16 do
			Out[I] = SChar(ToNumber(Hex:sub(I * 2 - 1, I * 2), 16) or 0)
		end
		return TConcat(Out)
	end,
	WriteXml = function(V)
		local Out = TCreate(16)
		for I = 1, 16 do
			Out[I] = SFmt("%02x", SByte(V, I) or 0)
		end
		return TConcat(Out)
	end,
}

PropType[0x20] = {
	Name = "Font",
	ReadBin = function(Data, N)
		local Out = TCreate(N)
		local P = 1
		for I = 1, N do
			local FLen, Np = SUnpack("<I4", Data, P)
			P = Np
			local Family = SSub(Data, P, P + FLen - 1)
			P += FLen
			local Weight, Np2 = SUnpack("<I2", Data, P)
			P = Np2
			local Style = SByte(Data, P)
			P += 1
			local CLen, Np3 = SUnpack("<I4", Data, P)
			P = Np3
			local Cached = SSub(Data, P, P + CLen - 1)
			P += CLen
			Out[I] = {Family = Family, Weight = Weight, Style = Style, CachedFaceId = Cached}
		end
		return Out
	end,
	WriteBin = function(Vals)
		local N = #Vals
		local Parts = TCreate(N)
		for I = 1, N do
			local V = Vals[I]
			local Fam = V.Family or ""
			local Cac = V.CachedFaceId or ""
			Parts[I] = SPack("<I4", #Fam) .. Fam .. SPack("<I2", V.Weight or 400) .. Chr[V.Style or 0] .. SPack("<I4", #Cac) .. Cac
		end
		return TConcat(Parts)
	end,
	XmlTag = "Font",
	ReadXml = function(_, Sub)
		local FamSub = Type(Sub.Family) == "table" and Sub.Family or {}
		local Family = Type(FamSub.url) == "string" and FamSub.url or (Type(Sub.Family) == "string" and Sub.Family or "")
		local WeightMap = {
			Thin = 100,
			ExtraLight = 200,
			Light = 300,
			Regular = 400,
			Medium = 500,
			SemiBold = 600,
			Bold = 700,
			ExtraBold = 800,
			Heavy = 900,
		}
		local StyleMap = {Normal = 0, Italic = 1}
		local Cf = Type(Sub.CachedFaceId) == "table" and Sub.CachedFaceId.url or ""
		return {
			Family = Family,
			Weight = ToNumber(Sub.Weight) or WeightMap[Sub.Weight or ""] or 400,
			Style = StyleMap[Sub.Style or "Normal"] or 0,
			CachedFaceId = Cf,
		}
	end,
	WriteXml = function(V)
		local StyleNames = {[0] = "Normal", [1] = "Italic"}
		local Out = "<Family><url>" .. XmlEscape(V.Family or "") .. "</url></Family>"
			.. "<Weight>" .. ToString(V.Weight or 400) .. "</Weight>"
			.. "<Style>" .. (StyleNames[V.Style or 0] or "Normal") .. "</Style>"
		if (V.CachedFaceId or "") ~= "" then
			Out ..= "<CachedFaceId><url>" .. XmlEscape(V.CachedFaceId) .. "</url></CachedFaceId>"
		end
		return Out
	end,
}

PropType[0x21] = {
	Name = "SecurityCapabilities",
	ReadBin = PropType[0x1B].ReadBin,
	WriteBin = PropType[0x1B].WriteBin,
	XmlTag = "SecurityCapabilities",
	ReadXml = function(S)
		return ToNumber(S) or 0
	end,
	WriteXml = function(V)
		return SFmt("%.0f", V or 0)
	end,
}

PropType[0x1E3] = {
	Name = "NetAssetRef",
	ReadBin = DeinterleaveU32,
	WriteBin = InterleaveU32,
	XmlTag = "NetAssetRef",
	ReadXml = function(S)
		return Base64Decode(S or "")
	end,
	WriteXml = function(V)
		return V or ""
	end,
}

PropType[0x1E2] = {
	Name = "BinaryString",
	ReadBin = ReadStrings,
	WriteBin = WriteStrings,
	XmlTag = "BinaryString",
	ReadXml = function(S)
		return Base64Decode(S or "")
	end,
	WriteXml = function(V)
		return Base64Encode(V or "")
	end,
}

PropType[0x22] = {
	Name = "Content",
	ReadBin = function(Data, N)
		local Buf = BufFromString(Data)
		local Out = TCreate(N)
		local SrcTypes = ColsI32(Buf, 0, N)
		local P = N * 4
		local UriCount = ReadU32(Buf, P)
		P += 4
		local Uris = TCreate(UriCount)
		for I = 1, UriCount do
			local ULen = ReadU32(Buf, P)
			Uris[I] = BufReadString(Buf, P + 4, ULen)
			P += 4 + ULen
		end
		local Ui = 0
		for I = 1, N do
			if SrcTypes[I] == 1 then
				Ui += 1
				Out[I] = Uris[Ui] or ""
			else
				Out[I] = ""
			end
		end
		return Out
	end,
	WriteBin = function(Vals)
		local N = #Vals
		local SrcTypeInts = TCreate(N)
		local UriParts = {}
		local Uc = 0
		for I = 1, N do
			local V = ToString(Vals[I] or "")
			if V ~= "" then
				SrcTypeInts[I] = 1
				Uc += 1
				UriParts[Uc] = SPack("<I4", #V) .. V
			else
				SrcTypeInts[I] = 0
			end
		end
		return InterleaveI32(SrcTypeInts) .. SPack("<I4", Uc) .. TConcat(UriParts) .. SPack("<I4", 0) .. SPack("<I4", 0)
	end,
	XmlTag = "Content",
	ReadXml = function(Text, Sub)
		if Type(Sub) == "table" then
			if Type(Sub.uri) == "string" then
				return Sub.uri
			end
			if Type(Sub.url) == "string" and Sub.url ~= "" then
				return Sub.url
			end
			if Sub.null ~= nil then
				return ""
			end
		end
		return Text or ""
	end,
	WriteXml = function(V)
		V = ToString(V or "")
		return V == "" and "<null></null>" or "<uri>" .. XmlEscape(V) .. "</uri>"
	end,
}

local UnknownType = {
	Name = "Unknown",
	ReadBin = function()
		return {}
	end,
	WriteBin = function()
		return ""
	end,
	XmlTag = "BinaryString",
	ReadXml = function(S)
		return S
	end,
	WriteXml = function(V)
		return ToString(V or "")
	end,
}

local function GetType(Id)
	return PropType[Id] or UnknownType
end

local XmlTagToTypeId = {}
for Id, Info in Pairs(PropType) do
	if Info.XmlTag then
		XmlTagToTypeId[Info.XmlTag] = Id
	end
end
XmlTagToTypeId["string"] = 0x01
XmlTagToTypeId["bool"] = 0x02
XmlTagToTypeId["int"] = 0x03
XmlTagToTypeId["float"] = 0x04
XmlTagToTypeId["double"] = 0x05
XmlTagToTypeId["BinaryString"] = 0x1E2
XmlTagToTypeId["ProtectedString"] = 0x1E4
XmlTagToTypeId["UniqueId"] = 0x1F
XmlTagToTypeId["Font"] = 0x20
XmlTagToTypeId["SecurityCapabilities"] = 0x21
XmlTagToTypeId["OptionalCoordinateFrame"] = 0x1E
XmlTagToTypeId["Content"] = 0x22
XmlTagToTypeId["NetAssetRef"] = 0x1E3

local RbxMagic = "<roblox!\x89\xFF\x0D\x0A\x1A\x0A\x00\x00"

local function MakeChunk(Name, Payload, UseZstd, CompressionLevel)
	local N = #Payload
	if not UseZstd and N <= 32 then
		return Name .. SPack("<I4", 0) .. SPack("<I4", N) .. SPack("<I4", 0) .. Payload
	end
	local Compressed = UseZstd and ZstdCompress(Payload, CompressionLevel) or Lz4Compress(Payload)
	if #Compressed < N then
		return Name .. SPack("<I4", #Compressed) .. SPack("<I4", N) .. SPack("<I4", 0) .. Compressed
	end
	return Name .. SPack("<I4", 0) .. SPack("<I4", N) .. SPack("<I4", 0) .. Payload
end

local function ParseSigEntries(Payload)
	local Pos = 1
	local Count
	Count, Pos = SUnpack("<I4", Payload, Pos)
	local Entries = TCreate(Count)
	for I = 1, Count do
		local UnknownA, PublicKeyId, UnknownB, SigLen
		UnknownA, Pos = SUnpack("<I4", Payload, Pos)
		PublicKeyId, Pos = SUnpack("<I4", Payload, Pos)
		UnknownB, Pos = SUnpack("<I4", Payload, Pos)
		SigLen, Pos = SUnpack("<I4", Payload, Pos)
		local Sig = SSub(Payload, Pos, Pos + SigLen - 1)
		Pos += SigLen
		Entries[I] = {UnknownA = UnknownA, PublicKeyId = PublicKeyId, UnknownB = UnknownB, Signature = Sig}
	end
	return Entries
end

local function BuildSigEntries(Entries)
	local Parts = TCreate(1 + #Entries * 5)
	local Pc = 1
	Parts[Pc] = SPack("<I4", #Entries)
	for I = 1, #Entries do
		local E = Entries[I]
		Pc += 1
		Parts[Pc] = SPack("<I4", E.UnknownA or 0)
		Pc += 1
		Parts[Pc] = SPack("<I4", E.PublicKeyId)
		Pc += 1
		Parts[Pc] = SPack("<I4", E.UnknownB or 0)
		Pc += 1
		Parts[Pc] = SPack("<I4", #E.Signature)
		Pc += 1
		Parts[Pc] = E.Signature
	end
	return TConcat(Parts)
end

local function ParseMetaChunk(Payload, Meta)
	local Sp = 1
	local Count
	Count, Sp = SUnpack("<I4", Payload, Sp)
	for _ = 1, Count do
		local K, V
		K, Sp = SUnpack("<s4", Payload, Sp)
		V, Sp = SUnpack("<s4", Payload, Sp)
		Meta[#Meta + 1] = {Key = K, Value = V}
	end
end

local function BuildMetaChunk(Meta)
	local Parts = {SPack("<I4", #Meta)}
	for _, E in IPairs(Meta) do
		Parts[#Parts + 1] = SPack("<s4", E.Key) .. SPack("<s4", E.Value)
	end
	return TConcat(Parts)
end

local function ParseSstrChunk(Payload, SharedStrs)
	local Sp = 1
	local _, Np = SUnpack("<I4", Payload, Sp)
	Sp = Np
	local Count, Np2 = SUnpack("<I4", Payload, Sp)
	Sp = Np2
	for I = 1, Count do
		local Key = SSub(Payload, Sp, Sp + 15)
		Sp += 16
		local S, Np3 = SUnpack("<s4", Payload, Sp)
		Sp = Np3
		SharedStrs[I - 1] = {Blob = S, Key = Key}
	end
end

local function ParseInstChunk(Payload, TypeMap, InstMap)
	local Sp = 1
	local TypeIdx, Np1 = SUnpack("<I4", Payload, Sp)
	Sp = Np1
	local CnLen, Np2 = SUnpack("<I4", Payload, Sp)
	Sp = Np2
	local ClassName = SSub(Payload, Sp, Sp + CnLen - 1)
	Sp += CnLen
	local IsService = SByte(Payload, Sp) ~= 0
	Sp += 1
	local Count, Np3 = SUnpack("<I4", Payload, Sp)
	Sp = Np3
	local Refs = ColsRef(BufFromString(Payload), Sp - 1, Count)
	Sp += Count * 4
	if IsService then
		Sp += Count
	end
	TypeMap[TypeIdx] = {ClassName = ClassName, Count = Count, Referents = Refs}
	for I = 1, Count do
		local Ref = Refs[I]
		InstMap[Ref] = {Referent = Ref, ClassName = ClassName, IsService = IsService, Properties = {}, Children = {}, Parent = nil}
	end
end

local function ParsePropChunk(Payload, TypeMap, InstMap, State)
	local Sp = 1
	local TypeIdx, Np1 = SUnpack("<I4", Payload, Sp)
	Sp = Np1
	local PnLen, Np2 = SUnpack("<I4", Payload, Sp)
	Sp = Np2
	local PropName = SSub(Payload, Sp, Sp + PnLen - 1)
	Sp += PnLen
	local TypeId = SByte(Payload, Sp)
	Sp += 1
	if TypeId == 0x1D then
		State.SawInternal = true
	end
	local Ti = TypeMap[TypeIdx]
	if TypeId == 0x01 and BinaryStringProps[PropName] then
		TypeId = 0x1E2
	end
	if TypeId == 0x1C and NetAssetProps[PropName] then
		TypeId = 0x1E3
	end
	if not Ti then
		return
	end
	local TypeInfo = GetType(TypeId)
	local Ok, Values = PCall(TypeInfo.ReadBin, SSub(Payload, Sp), Ti.Count)
	if not Ok then
		return
	end
	local Refs = Ti.Referents
	for I = 1, #Refs do
		local Inst = InstMap[Refs[I]]
		if Inst and Values[I] ~= nil then
			Inst.Properties[PropName] = {TypeId = TypeId, Value = Values[I]}
		end
	end
end

local function ParsePrntChunk(Payload, InstMap, Roots, Counter)
	local Sp = 2
	local Count, Np = SUnpack("<I4", Payload, Sp)
	Sp = Np
	local Buf = BufFromString(Payload)
	local ChildRefs = ColsRef(Buf, Sp - 1, Count)
	local ParentRefs = ColsRef(Buf, Sp - 1 + Count * 4, Count)
	for I = 1, Count do
		local Child = InstMap[ChildRefs[I]]
		local Parent = InstMap[ParentRefs[I]]
		if Child then
			Child.Parent = Parent
			if Parent then
				local Cc = #Parent.Children + 1
				Parent.Children[Cc] = Child
			else
				Counter.Roots += 1
				Roots[Counter.Roots] = Child
			end
		end
	end
end

local function ParseBinary(Data, InternalRbxm)
	Assert(SSub(Data, 1, 16) == RbxMagic, "Not a valid .rbxm binary file")
	local DataLen = #Data
	local Pos = 17
	local _, Np2 = SUnpack("<I4", Data, Pos)
	Pos = Np2
	local _, Np3 = SUnpack("<I4", Data, Pos)
	Pos = Np3
	Pos += 8
	local TypeMap = {}
	local InstMap = {}
	local SharedStrs = {}
	local Roots = {}
	local Counter = {Roots = 0}
	local SigChunks = {}
	local Meta = {}
	local Scc = 0
	local State = {SawInternal = false}
	while Pos <= DataLen do
		if Pos + 15 > DataLen then
			break
		end
		local ChunkName = SSub(Data, Pos, Pos + 3)
		Pos += 4
		local CLen = SUnpack("<I4", Data, Pos)
		Pos += 4
		local ULen = SUnpack("<I4", Data, Pos)
		Pos += 4
		Pos += 4
		if Type(CLen) ~= "number" or Type(ULen) ~= "number" or CLen < 0 or ULen < 0 or CLen > DataLen or ULen > DataLen * 8 then
			break
		end
		if SSub(ChunkName, 1, 3) == "END" then
			break
		end
		local Payload
		if CLen == 0 then
			if Pos + ULen - 1 <= DataLen then
				Payload = SSub(Data, Pos, Pos + ULen - 1)
			end
			Pos = MMin(Pos + ULen, DataLen + 1)
		else
			if Pos + CLen - 1 <= DataLen then
				if SSub(Data, Pos, Pos + 3) == ZstdMagic then
					local Ok, Result = PCall(ZstdDecompress, SSub(Data, Pos, Pos + CLen - 1))
					if Ok then
						Payload = Result
					end
				else
					local Ok, Result = PCall(Lz4Decompress, SSub(Data, Pos, Pos + CLen - 1), ULen)
					if Ok then
						Payload = Result
					end
				end
			end
			Pos = MMin(Pos + CLen, DataLen + 1)
		end
		if Payload == nil then
			continue
		end
		if ChunkName == "META" then
			PCall(ParseMetaChunk, Payload, Meta)
		elseif ChunkName == "SSTR" then
			PCall(ParseSstrChunk, Payload, SharedStrs)
		elseif ChunkName == "INST" then
			PCall(ParseInstChunk, Payload, TypeMap, InstMap)
		elseif ChunkName == "PROP" then
			PCall(ParsePropChunk, Payload, TypeMap, InstMap, State)
		elseif ChunkName == "SIGU" or ChunkName == "SIGN" or ChunkName == "HASH" then
			State.SawInternal = true
			local CName = ChunkName:gsub("%z", "")
			local Entries, Verified = nil, nil
			if CName == "SIGN" or CName == "SIGU" then
				local Ok, Result = PCall(ParseSigEntries, Payload)
				if Ok then
					Entries = Result
					local Ok2, Rebuilt = PCall(BuildSigEntries, Entries)
					Verified = Ok2 and Rebuilt == Payload
				end
			end
			Scc += 1
			SigChunks[Scc] = {Name = CName, Payload = Payload, Entries = Entries, EntriesVerified = Verified}
		elseif ChunkName == "PRNT" then
			PCall(ParsePrntChunk, Payload, InstMap, Roots, Counter)
		end
	end
	local Rc = Counter.Roots
	if Rc == 0 and Next(InstMap) then
		for _, Inst in Pairs(InstMap) do
			if Inst.Parent == nil then
				Rc += 1
				Roots[Rc] = Inst
			end
		end
	end
	if Rc == 0 and Next(InstMap) then
		local IsChild = {}
		for _, Inst in Pairs(InstMap) do
			local Ch = Inst.Children
			for I = 1, #Ch do
				IsChild[Ch[I].Referent] = true
			end
		end
		for _, Inst in Pairs(InstMap) do
			if not IsChild[Inst.Referent] then
				Rc += 1
				Roots[Rc] = Inst
			end
		end
	end
	if Rc == 0 and Next(InstMap) then
		for _, Inst in Pairs(InstMap) do
			Inst.Children = {}
			Rc += 1
			Roots[Rc] = Inst
		end
	end
	if Scc > 0 then
		for _, Inst in Pairs(InstMap) do
			local Ch = Inst.Children
			if #Ch > 1 then
				TSort(Ch, function(A, B)
					return A.Referent < B.Referent
				end)
			end
		end
	end
	local SharedBlobs = {}
	local SharedKeys = {}
	for Idx, Entry in Pairs(SharedStrs) do
		SharedBlobs[Idx] = Entry.Blob
		SharedKeys[Idx] = Entry.Key
	end
	if State.SawInternal and not InternalRbxm then
		Error("BinaryToXML: this .rbxm contains internal-only Roblox data (a Bytecode property and/or SIGN/SIGU/HASH chunks) that never appears in a normal Studio/public-API .rbxm. Pass InternalRbxm=true to BinaryToXML(...) to convert it.", 0)
	end
	return Roots, SharedBlobs, SharedKeys, SigChunks, Meta
end

local EmptyAttrs = TFreeze({})

local function Tokenize(Xml)
	local Tc = 0
	local Tokens = {}
	local Pos = 1
	local N = #Xml
	while Pos <= N do
		local C = SByte(Xml, Pos)
		if C ~= 60 then
			local E = SFind(Xml, "<", Pos, true)
			local S = SFind(Xml, "%S", Pos)
			local Keep = S ~= nil and (not E or S < E)
			if not Keep and E and SByte(Xml, E + 1) == 47 then
				local Prev = Tokens[Tc]
				if Prev and Prev.Type == "open" then
					Keep = true
				end
			end
			if Keep then
				local Text = SSub(Xml, Pos, E and E - 1 or N)
				if SFind(Text, "&", 1, true) then
					Text = XmlUnescape(Text)
				end
				Tc += 1
				Tokens[Tc] = {Type = "text", Text = Text}
			end
			Pos = E or N + 1
		else
			local C2 = SByte(Xml, Pos + 1)
			if C2 == 33 then
				local C3 = SByte(Xml, Pos + 2)
				if C3 == 45 and SByte(Xml, Pos + 3) == 45 then
					local E = SFind(Xml, "-->", Pos + 4, true)
					local CText = SSub(Xml, Pos + 4, E and E - 1 or N)
					if SFind(CText, "RBXSIG:", 1, true) then
						Tc += 1
						Tokens[Tc] = {Type = "rbxsig", Text = CText}
					end
					Pos = E and E + 3 or N + 1
				elseif C3 == 91 and SSub(Xml, Pos, Pos + 8) == "<![CDATA[" then
					local E = SFind(Xml, "]]>", Pos + 9, true)
					if E then
						Tc += 1
						Tokens[Tc] = {Type = "cdata", Text = SSub(Xml, Pos + 9, E - 1)}
						Pos = E + 3
					else
						Pos = N + 1
					end
				else
					local E = SFind(Xml, ">", Pos + 2, true)
					Pos = E and E + 1 or N + 1
				end
			elseif C2 == 63 then
				local E = SFind(Xml, "?>", Pos + 2, true)
				Pos = E and E + 2 or N + 1
			elseif C2 == 47 then
				local _, FastEnd, FastName = SFind(Xml, "^</([%w:_%.%-]+)>", Pos)
				if FastEnd then
					Tc += 1
					Tokens[Tc] = {Type = "close", Name = FastName}
					Pos = FastEnd + 1
				else
					local E = SFind(Xml, ">", Pos + 2, true)
					if not E then
						break
					end
					local Name = SSub(Xml, Pos + 2, E - 1)
					if SFind(Name, "[^%w:_%.%-]") then
						Name = Name:match("^%s*([%w:_%.-]*)%s*")
					end
					Tc += 1
					Tokens[Tc] = {Type = "close", Name = Name}
					Pos = E + 1
				end
			else
				local _, FastEnd, FastName, FastAttr = SFind(Xml, '^<([%w:_%.%-]+) name="([^"]*)">', Pos)
				if FastEnd then
					Tc += 1
					Tokens[Tc] = {Type = "open", Name = FastName, Attrs = {name = SFind(FastAttr, "&", 1, true) and XmlUnescape(FastAttr) or FastAttr}}
					Pos = FastEnd + 1
					continue
				end
				_, FastEnd, FastName = SFind(Xml, "^<([%w:_%.%-]+)>", Pos)
				if FastEnd then
					Tc += 1
					Tokens[Tc] = {Type = "open", Name = FastName, Attrs = EmptyAttrs}
					Pos = FastEnd + 1
					continue
				end
				local E = SFind(Xml, ">", Pos + 1, true)
				if not E then
					break
				end
				local Tag = SSub(Xml, Pos + 1, E - 1)
				Pos = E + 1
				local SelfClose = SByte(Tag, #Tag) == 47
				if SelfClose then
					Tag = SSub(Tag, 1, -2)
				end
				local TName, OnlyName = Tag:match('^([%w:_%.%-]+) name="([^"]*)"$')
				local Attrs
				if TName then
					Attrs = {name = SFind(OnlyName, "&", 1, true) and XmlUnescape(OnlyName) or OnlyName}
				else
					TName = Tag:match("^%s*([%w:_%.-]+)")
					if TName then
						Attrs = EmptyAttrs
						if SFind(Tag, "=", 1, true) then
							Attrs = {}
							for K, V in Tag:gmatch('%s+([%w:_%-]+)%s*=%s*"([^"]*)"') do
								Attrs[K] = SFind(V, "&", 1, true) and XmlUnescape(V) or V
							end
							if SFind(Tag, "'", 1, true) then
								for K, V in Tag:gmatch("%s+([%w:_%-]+)%s*=%s*'([^']*)'") do
									Attrs[K] = SFind(V, "&", 1, true) and XmlUnescape(V) or V
								end
							end
						end
					end
				end
				if TName then
					Tc += 1
					Tokens[Tc] = {Type = SelfClose and "selfclose" or "open", Name = TName, Attrs = Attrs}
				end
			end
		end
	end
	return Tokens
end

local function Trim(Text)
	local B1 = SByte(Text, 1)
	if B1 and (B1 <= 32 or SByte(Text, -1) <= 32) then
		return Text:match("^%s*(.-)%s*$")
	end
	return Text
end

local function ParseElement(Tokens, Ti, CloseName, Raw)
	local FirstText = ""
	local TextParts
	local Tpc = 0
	local Sub
	local HasCdata = false
	local Nt = #Tokens
	while Ti <= Nt do
		local Tok = Tokens[Ti]
		local Kind = Tok.Type
		if Kind == "close" and Tok.Name == CloseName then
			local Text
			if Tpc == 0 then
				Text = ""
			elseif Tpc == 1 then
				Text = FirstText
			else
				Text = TConcat(TextParts)
			end
			return (HasCdata or Raw) and Text or Trim(Text), Sub or EmptyAttrs, Ti + 1
		elseif Kind == "text" or Kind == "cdata" then
			if Kind == "cdata" then
				HasCdata = true
			end
			Tpc += 1
			if Tpc == 1 then
				FirstText = Tok.Text
			else
				if Tpc == 2 then
					TextParts = {FirstText}
				end
				TextParts[Tpc] = Tok.Text
			end
			Ti += 1
		elseif Kind == "open" then
			local ChildName = Tok.Name
			Ti += 1
			local ChildText, ChildSub, NewTi = ParseElement(Tokens, Ti, ChildName)
			Ti = NewTi
			if not Sub then
				Sub = {}
			end
			Sub[ChildName] = Next(ChildSub) and ChildSub or ChildText
		elseif Kind == "selfclose" then
			if not Sub then
				Sub = {}
			end
			Sub[Tok.Name] = ""
			Ti += 1
		else
			Ti += 1
		end
	end
	local Text
	if Tpc == 0 then
		Text = ""
	elseif Tpc == 1 then
		Text = FirstText
	else
		Text = TConcat(TextParts)
	end
	return (HasCdata or Raw) and Text or Trim(Text), Sub or EmptyAttrs, Ti
end

local function ParseProperties(Tokens, Ti)
	local Props = {}
	local Nt = #Tokens
	while Ti <= Nt do
		local Tok = Tokens[Ti]
		if Tok.Type == "close" and Tok.Name == "Properties" then
			return Props, Ti + 1
		elseif Tok.Type == "open" or Tok.Type == "selfclose" then
			local PropTag = Tok.Name
			local PropName = Tok.Attrs and Tok.Attrs.name
			if Tok.Type == "selfclose" then
				if PropName then
					Props[PropName] = {XmlTag = PropTag, Text = "", Sub = EmptyAttrs, Attrs = Tok.Attrs}
				end
				Ti += 1
			else
				Ti += 1
				local Text, Sub, NewTi = ParseElement(Tokens, Ti, PropTag, PropTag == "string" or PropTag == "ProtectedString")
				Ti = NewTi
				if PropName then
					Props[PropName] = {XmlTag = PropTag, Text = Text, Sub = Sub, Attrs = Tok.Attrs}
				end
			end
		else
			Ti += 1
		end
	end
	return Props, Ti
end

local ParseXmlItems
ParseXmlItems = function(Tokens, Ti, RefCounter, StopTag)
	StopTag = StopTag or "roblox"
	local Nc = 0
	local Nodes = {}
	local Nt = #Tokens
	while Ti <= Nt do
		local Tok = Tokens[Ti]
		if Tok.Type == "close" then
			if Tok.Name == StopTag then
				return Nodes, Ti
			else
				Ti += 1
			end
		elseif Tok.Type == "open" and Tok.Name == "Item" then
			local ClassName = Tok.Attrs and Tok.Attrs.class or "Unknown"
			local XmlRef = Tok.Attrs and Tok.Attrs.referent or nil
			RefCounter[1] += 1
			local Node = {Referent = RefCounter[1], ClassName = ClassName, XmlRef = XmlRef, Properties = {}, Children = {}, Parent = nil}
			Ti += 1
			local Nch = 0
			while Ti <= Nt do
				local Inner = Tokens[Ti]
				if Inner.Type == "close" and Inner.Name == "Item" then
					Ti += 1
					break
				elseif Inner.Type == "open" and Inner.Name == "Properties" then
					Ti += 1
					local Props, NewTi = ParseProperties(Tokens, Ti)
					Ti = NewTi
					Node.Properties = Props
				elseif Inner.Type == "open" and Inner.Name == "Item" then
					local Children, NewTi = ParseXmlItems(Tokens, Ti, RefCounter, "Item")
					Ti = NewTi
					for I = 1, #Children do
						local Child = Children[I]
						Nch += 1
						Child.Parent = Node
						Node.Children[Nch] = Child
					end
				else
					Ti += 1
				end
			end
			Nc += 1
			Nodes[Nc] = Node
		else
			Ti += 1
		end
	end
	return Nodes, Ti
end

local function ParseXml(Xml)
	local Tokens = Tokenize(Xml)
	local Ti = 1
	local Nt = #Tokens
	while Ti <= Nt and not (Tokens[Ti].Type == "open" and Tokens[Ti].Name == "roblox") do
		Ti += 1
	end
	if Ti > Nt then
		Error("RBXConverter: no <roblox> root element found")
	end
	Ti += 1
	local RefCounter = {0}
	local XmlSharedStrings = {}
	local XmlSigChunks = {}
	local XmlMeta = {}
	local TmpTi = Ti
	while TmpTi <= Nt do
		local Tok = Tokens[TmpTi]
		if Tok.Type == "rbxsig" then
			local Name, B64 = Tok.Text:match("RBXSIG:(%w+):(%S+)")
			if Name and B64 then
				XmlSigChunks[#XmlSigChunks + 1] = {Name = Name, Payload = Base64Decode(B64)}
			end
			TmpTi += 1
		elseif Tok.Type == "selfclose" and Tok.Name == "Meta" then
			XmlMeta[#XmlMeta + 1] = {Key = Tok.Attrs and Tok.Attrs.name or "", Value = ""}
			TmpTi += 1
		elseif Tok.Type == "open" and Tok.Name == "Meta" then
			local Key = Tok.Attrs and Tok.Attrs.name or ""
			TmpTi += 1
			local Value = ""
			if Tokens[TmpTi] and Tokens[TmpTi].Type == "text" then
				Value = Tokens[TmpTi].Text
				TmpTi += 1
			end
			if Tokens[TmpTi] and Tokens[TmpTi].Type == "close" and Tokens[TmpTi].Name == "Meta" then
				TmpTi += 1
			end
			XmlMeta[#XmlMeta + 1] = {Key = Key, Value = Value}
		elseif Tok.Type == "open" and Tok.Name == "SharedStrings" then
			TmpTi += 1
			while TmpTi <= Nt do
				local T = Tokens[TmpTi]
				if T.Type == "close" and T.Name == "SharedStrings" then
					TmpTi += 1
					break
				end
				if T.Type == "open" and T.Name == "SharedString" then
					local Key = T.Attrs and T.Attrs.md5 or ""
					TmpTi += 1
					local Content = ""
					while TmpTi <= Nt do
						local T2 = Tokens[TmpTi]
						if T2.Type == "close" and T2.Name == "SharedString" then
							TmpTi += 1
							break
						end
						if T2.Type == "text" then
							Content ..= T2.Text
						end
						TmpTi += 1
					end
					XmlSharedStrings[Key] = Base64Decode((Content:gsub("%s", "")))
				else
					TmpTi += 1
				end
			end
		else
			TmpTi += 1
		end
	end
	local Roots = ParseXmlItems(Tokens, Ti, RefCounter, "roblox")
	return Roots, XmlSharedStrings, XmlSigChunks, XmlMeta
end

local PropDefaults = {
	[0x01] = "", [0x02] = false,
	[0x03] = 0, [0x04] = 0, [0x05] = 0, [0x0B] = 0, [0x12] = 0, [0x13] = -1, [0x1B] = 0, [0x21] = 0, [0x22] = "",
	[0x06] = {Scale = 0, Offset = 0},
	[0x07] = {XScale = 0, YScale = 0, XOffset = 0, YOffset = 0},
	[0x08] = {Ox = 0, Oy = 0, Oz = 0, Dx = 0, Dy = 0, Dz = 0},
	[0x0C] = {R = 0, G = 0, B = 0}, [0x1A] = {R = 0, G = 0, B = 0},
	[0x0D] = {X = 0, Y = 0},
	[0x0E] = {X = 0, Y = 0, Z = 0}, [0x14] = {X = 0, Y = 0, Z = 0},
	[0x10] = {R = CFIdentity, X = 0, Y = 0, Z = 0},
	[0x15] = {}, [0x16] = {},
	[0x17] = {Min = 0, Max = 1},
	[0x18] = {MinX = 0, MinY = 0, MaxX = 0, MaxY = 0},
	[0x19] = {Custom = false},
	[0x1C] = 0, [0x1D] = "", [0x1E] = false, [0x1E2] = "", [0x1E4] = "",
	[0x1F] = SRep("\0", 16),
	[0x20] = {Family = "", Weight = 400, Style = 0, CachedFaceId = ""},
}

local ExpectedTypes = {IntValue = {Value = 0x1B}}

local TemplateCache = {}
local function GetTemplate(ClassName)
	local T = TemplateCache[ClassName]
	if T == nil then
		local Ok, Inst = PCall(Instance.new, ClassName)
		T = Ok and Inst or false
		TemplateCache[ClassName] = T
	end
	return T or nil
end

local TemplatePropCache = {}
local function ReadTemplateProp(ClassName, PName)
	local Key = ClassName .. "|" .. PName
	local Cached = TemplatePropCache[Key]
	if Cached ~= nil then
		return Cached or nil
	end
	local Found = false
	local T = GetTemplate(ClassName)
	if T then
		local Names = {PName, PName:sub(1, 1):upper() .. PName:sub(2), (PName:gsub("3uint8$", ""))}
		for _, Name in IPairs(Names) do
			local Ok, V = PCall(function()
				return T[Name]
			end)
			if Ok and V ~= nil then
				Found = V
				break
			end
		end
	end
	TemplatePropCache[Key] = Found
	return Found or nil
end

local TypeofById = {
	[0x01] = "string", [0x1E4] = "string", [0x02] = "boolean",
	[0x03] = "number", [0x04] = "number", [0x05] = "number", [0x1B] = "number",
	[0x0B] = "BrickColor", [0x12] = "EnumItem", [0x0C] = "Color3", [0x1A] = "Color3",
	[0x0D] = "Vector2", [0x0E] = "Vector3", [0x06] = "UDim", [0x07] = "UDim2",
	[0x10] = "CFrame", [0x17] = "NumberRange", [0x18] = "Rect", [0x20] = "Font",
	[0x15] = "NumberSequence", [0x16] = "ColorSequence",
}

local MismatchCache = {}
local function IsMismatch(ClassName, PName, TypeId)
	local Want = TypeofById[TypeId]
	if not Want then
		return false
	end
	local ByClass = MismatchCache[ClassName]
	if not ByClass then
		ByClass = {}
		MismatchCache[ClassName] = ByClass
	end
	local ByProp = ByClass[PName]
	if not ByProp then
		ByProp = {}
		ByClass[PName] = ByProp
	end
	local Cached = ByProp[TypeId]
	if Cached ~= nil then
		return Cached
	end
	local Result = false
	local V = ReadTemplateProp(ClassName, PName)
	if V ~= nil then
		local Got = typeof(V)
		if Got ~= Want and not (Want == "string" and Got == "Content") then
			Result = true
		end
	end
	ByProp[TypeId] = Result
	return Result
end

local function ToStored(TypeId, V)
	local Tv = typeof(V)
	if TypeId == 0x01 or TypeId == 0x1E4 or TypeId == 0x22 then
		if Tv == "string" then
			return V
		end
	elseif TypeId == 0x02 then
		if Tv == "boolean" then
			return V
		end
	elseif TypeId == 0x03 or TypeId == 0x04 or TypeId == 0x05 or TypeId == 0x1B then
		if Tv == "number" then
			return V
		end
	elseif TypeId == 0x0B then
		if Tv == "BrickColor" then
			return V.Number
		end
	elseif TypeId == 0x12 then
		if Tv == "EnumItem" then
			return V.Value
		end
	elseif TypeId == 0x0C then
		if Tv == "Color3" then
			return {R = V.R, G = V.G, B = V.B}
		end
	elseif TypeId == 0x1A then
		if Tv == "Color3" then
			return {R = MFloor(V.R * 255 + 0.5), G = MFloor(V.G * 255 + 0.5), B = MFloor(V.B * 255 + 0.5)}
		end
	elseif TypeId == 0x0D then
		if Tv == "Vector2" then
			return {X = V.X, Y = V.Y}
		end
	elseif TypeId == 0x0E then
		if Tv == "Vector3" then
			return {X = V.X, Y = V.Y, Z = V.Z}
		end
	elseif TypeId == 0x06 then
		if Tv == "UDim" then
			return {Scale = V.Scale, Offset = V.Offset}
		end
	elseif TypeId == 0x07 then
		if Tv == "UDim2" then
			return {XScale = V.X.Scale, XOffset = V.X.Offset, YScale = V.Y.Scale, YOffset = V.Y.Offset}
		end
	elseif TypeId == 0x10 then
		if Tv == "CFrame" then
			local X, Y, Z, R00, R01, R02, R10, R11, R12, R20, R21, R22 = V:GetComponents()
			return {X = X, Y = Y, Z = Z, R = {R00, R01, R02, R10, R11, R12, R20, R21, R22}}
		end
	elseif TypeId == 0x17 then
		if Tv == "NumberRange" then
			return {Min = V.Min, Max = V.Max}
		end
	elseif TypeId == 0x18 then
		if Tv == "Rect" then
			return {MinX = V.Min.X, MinY = V.Min.Y, MaxX = V.Max.X, MaxY = V.Max.Y}
		end
	elseif TypeId == 0x20 then
		if Tv == "Font" then
			return {Family = V.Family, Weight = V.Weight.Value, Style = V.Style.Value, CachedFaceId = ""}
		end
	elseif TypeId == 0x15 then
		if Tv == "NumberSequence" then
			local K = {}
			for I, P in IPairs(V.Keypoints) do
				K[I] = {T = P.Time, V = P.Value, E = P.Envelope}
			end
			return K
		end
	elseif TypeId == 0x16 then
		if Tv == "ColorSequence" then
			local K = {}
			for I, P in IPairs(V.Keypoints) do
				K[I] = {T = P.Time, R = P.Value.R, G = P.Value.G, B = P.Value.B, E = 0}
			end
			return K
		end
	end
	return nil
end

local function SerializeBinary(Roots, XmlSharedStrings, UseZstd, SigChunks, InternalRbxm, Meta, CompressionLevel)
	if SigChunks and #SigChunks > 0 and not InternalRbxm then
		Error("XMLToBinary: this XML embeds internal Roblox chunks (RBXSIG comments for SIGN/SIGU/HASH) that only exist in the internal RBXM/RBXL format. Pass InternalRbxm=true to XMLToBinary(...) to include them, or remove the RBXSIG comments to produce an ordinary public .rbxm.", 0)
	end
	local AllInsts = {}
	local Ac = 0
	local Stack = {}
	local Sp = 0
	for I = #Roots, 1, -1 do
		Sp += 1
		Stack[Sp] = Roots[I]
	end
	while Sp > 0 do
		local Node = Stack[Sp]
		Stack[Sp] = nil
		Sp -= 1
		Ac += 1
		AllInsts[Ac] = Node
		local Ch = Node.Children
		for I = #Ch, 1, -1 do
			Sp += 1
			Stack[Sp] = Ch[I]
		end
	end
	local Na = Ac
	local RefMap = {}
	for I = 1, Na do
		RefMap[AllInsts[I]] = I - 1
	end

	for I = 1, Na do
		local Inst = AllInsts[I]
		local P = Inst.Properties
		local Bc = P.BrickColor
		if Bc and Type(Bc) == "table" and Bc.XmlTag == "BrickColor" then
			local T = GetTemplate(Inst.ClassName)
			local IsPart = false
			if T then
				local Ok, R = PCall(T.IsA, T, "BasePart")
				IsPart = Ok and R == true
			end
			if IsPart then
				if not P.Color3uint8 then
					local Ok, C = PCall(function()
						return BrickColor.new(ToNumber(Bc.Text) or 194).Color
					end)
					if Ok and C then
						P.Color3uint8 = {
							XmlTag = "Color3uint8",
							Text = "",
							Sub = {
								R = MFloor(C.R * 255 + 0.5),
								G = MFloor(C.G * 255 + 0.5),
								B = MFloor(C.B * 255 + 0.5),
							},
							Attrs = EmptyAttrs,
						}
					end
				end
				P.BrickColor = nil
			end
		end
	end

	local XmlRefNodeMap = {}
	for I = 1, Na do
		local Inst = AllInsts[I]
		if Inst.XmlRef then
			XmlRefNodeMap[Inst.XmlRef] = Inst
		end
	end
	local SstrBlobs = {}
	local SstrKeyToIdx = {}
	local Sc = 0
	if XmlSharedStrings and Next(XmlSharedStrings) then
		local Keys = {}
		for Key in Pairs(XmlSharedStrings) do
			Keys[#Keys + 1] = Key
		end
		TSort(Keys)
		for _, Key in IPairs(Keys) do
			Sc += 1
			SstrBlobs[Sc] = XmlSharedStrings[Key]
			SstrKeyToIdx[Key] = Sc - 1
		end
	end
	local TypeOrder = {}
	local TypeIndexMap = {}
	local Toc = 0
	for I = 1, Na do
		local Cn = AllInsts[I].ClassName
		if not TypeIndexMap[Cn] then
			Toc += 1
			TypeIndexMap[Cn] = Toc
			TypeOrder[Toc] = Cn
		end
	end
	local ClassGroups = {}
	for I = 1, Na do
		local Cn = AllInsts[I].ClassName
		local G = ClassGroups[Cn]
		if not G then
			G = {}
			ClassGroups[Cn] = G
		end
		G[#G + 1] = AllInsts[I]
	end
	local Ic = 0
	local InstChunks = TCreate(Toc)
	for Ti = 1, Toc do
		local ClassName = TypeOrder[Ti]
		local Group = ClassGroups[ClassName]
		local Ng = #Group
		local Refs = TCreate(Ng)
		for I = 1, Ng do
			Refs[I] = RefMap[Group[I]]
		end
		local IsService = ServiceClasses[ClassName] or false
		local Payload = SPack("<I4", Ti - 1)
			.. SPack("<I4", #ClassName)
			.. ClassName
			.. (IsService and "\x01" or "\x00")
			.. SPack("<I4", Ng)
			.. InterleaveRef(Refs)
		if IsService then
			Payload = Payload .. SRep("\x01", Ng)
		end
		Ic += 1
		InstChunks[Ic] = MakeChunk("INST", Payload, UseZstd, CompressionLevel)
	end
	local PropNames = {}
	for I = 1, Na do
		local Inst = AllInsts[I]
		local Cn = Inst.ClassName
		local Pm = PropNames[Cn]
		if not Pm then
			Pm = {}
			PropNames[Cn] = Pm
		end
		for PName in Pairs(Inst.Properties) do
			Pm[PName] = true
		end
	end
	local Pcc = 0
	local PropChunks = {}
	for Ti = 1, Toc do
		local ClassName = TypeOrder[Ti]
		local Group = ClassGroups[ClassName]
		local Ng = #Group
		local PNames = {}
		local Pnc = 0
		for PName in Pairs(PropNames[ClassName] or {}) do
			Pnc += 1
			PNames[Pnc] = PName
		end
		TSort(PNames)
		for Pi = 1, Pnc do
			local PName = PNames[Pi]
			local TypeId = nil
			local Vals = TCreate(Ng)
			for I = 1, Ng do
				local Prop = Group[I].Properties[PName]
				if Prop and Type(Prop) == "table" then
					if Prop.TypeId then
						if not TypeId then
							TypeId = Prop.TypeId
						end
						Vals[I] = Prop.Value
					elseif Prop.XmlTag then
						local RawTid = XmlTagToTypeId[Prop.XmlTag] or 0x01
						local Tid = RawTid
						if RawTid == 0x1E4 and Prop.Attrs and Prop.Attrs["roblox:type"] == "Bytecode" then
							if not InternalRbxm then
								Error("XMLToBinary: property '" .. PName .. "' is marked roblox:type=\"Bytecode\" (internal Roblox bytecode). Pass InternalRbxm=true to XMLToBinary(...) to write it back as 0x1D Bytecode, otherwise it will silently downgrade to a plain 0x01 ProtectedString/Source.", 0)
							end
							Tid = 0x1D
						end
						local Want = ExpectedTypes[ClassName] and ExpectedTypes[ClassName][PName]
						if Want and Want ~= Tid and (Tid == 0x03 or Tid == 0x04 or Tid == 0x05) then
							Tid = Want
						end
						if IsMismatch(ClassName, PName, Tid) then
							continue
						end
						if not TypeId then
							TypeId = Tid
						end
						local Info = GetType(Tid)
						local V = Prop.Cached ~= nil and Prop.Cached or Info.ReadXml(Prop.Text or "", Prop.Sub or {})
						Prop.Cached = V
						if V ~= nil then
							if Tid == 0x1C then
								local Key = Prop.Text or ""
								local Idx = SstrKeyToIdx[Key]
								if Idx == nil then
									Sc += 1
									SstrBlobs[Sc] = ""
									SstrKeyToIdx[Key] = Sc - 1
									Idx = Sc - 1
								end
								Vals[I] = Idx
							elseif Tid == 0x1E3 then
								local Key = Prop.Text or ""
								local Idx = SstrKeyToIdx[Key]
								if Idx == nil then
									local Blob = Base64Decode(Key)
									Sc += 1
									SstrBlobs[Sc] = Blob
									SstrKeyToIdx[Key] = Sc - 1
									Idx = Sc - 1
								end
								Vals[I] = Idx
							elseif Tid == 0x13 then
								local Pt = Prop.Text or ""
								if Pt ~= "" and Pt ~= "null" then
									local RefNode = XmlRefNodeMap[Pt]
									Vals[I] = RefNode and RefMap[RefNode] or -1
								else
									Vals[I] = -1
								end
							else
								Vals[I] = V
							end
						end
					end
				end
			end
			if not TypeId then
				continue
			end
			local TypeInfo = GetType(TypeId)
			local TemplateDefault
			local NeedDefault = false
			for I = 1, Ng do
				if Vals[I] == nil then
					NeedDefault = true
					break
				end
			end
			if NeedDefault then
				local Tv = ReadTemplateProp(ClassName, PName)
				if Tv ~= nil then
					TemplateDefault = ToStored(TypeId, Tv)
				end
			end
			for I = 1, Ng do
				if Vals[I] == nil then
					local Default = TemplateDefault
					if Default == nil then
						Default = PropDefaults[TypeId]
					end
					if Default ~= nil then
						Vals[I] = Default
					else
						Vals[I] = 0
					end
				end
			end
			local BinData
			local BinTypeId
			if TypeId == 0x22 and PName:sub(-7) ~= "Content" then
				BinTypeId = 0x01
				BinData = PropType[0x01].WriteBin(Vals)
			elseif TypeId == 0x22 then
				BinTypeId = 0x22
				BinData = TypeInfo.WriteBin(Vals)
			elseif TypeId == 0x1E2 then
				BinTypeId = 0x01
				BinData = TypeInfo.WriteBin(Vals)
			elseif TypeId == 0x1E3 then
				BinTypeId = 0x1C
				BinData = TypeInfo.WriteBin(Vals)
			elseif TypeId == 0x1E4 then
				BinTypeId = 0x01
				BinData = TypeInfo.WriteBin(Vals)
			else
				BinTypeId = TypeId
				BinData = TypeInfo.WriteBin(Vals)
			end
			if BinData and #BinData > 0 then
				local Payload = SPack("<I4I4", Ti - 1, #PName) .. PName .. Chr[BinTypeId] .. BinData
				Pcc += 1
				PropChunks[Pcc] = MakeChunk("PROP", Payload, UseZstd, CompressionLevel)
			end
		end
	end
	local SstrChunk
	if Sc > 0 then
		local Sp2 = 0
		local SParts = TCreate(Sc * 2 + 2)
		Sp2 += 1
		SParts[Sp2] = SPack("<I4", 0)
		Sp2 += 1
		SParts[Sp2] = SPack("<I4", Sc)
		for I = 1, Sc do
			local Blob = SstrBlobs[I]
			Sp2 += 1
			SParts[Sp2] = NewBlobKey(Blob)
			Sp2 += 1
			SParts[Sp2] = SPack("<I4", #Blob) .. Blob
		end
		SstrChunk = MakeChunk("SSTR", TConcat(SParts), UseZstd, CompressionLevel)
	end
	local MetaChunk
	if Meta and #Meta > 0 then
		MetaChunk = MakeChunk("META", BuildMetaChunk(Meta), UseZstd, CompressionLevel)
	end
	local ChildRefs = TCreate(Na)
	local ParentRefs = TCreate(Na)
	for I = 1, Na do
		local Inst = AllInsts[I]
		ChildRefs[I] = RefMap[Inst]
		ParentRefs[I] = Inst.Parent and RefMap[Inst.Parent] or -1
	end
	local PrntPayload = "\x00" .. SPack("<I4", Na) .. InterleaveRef(ChildRefs) .. InterleaveRef(ParentRefs)
	local PrntChunk = MakeChunk("PRNT", PrntPayload, UseZstd, CompressionLevel)
	local EndPayload = "</roblox>"
	local EndChunk = "END\0" .. SPack("<I4", 0) .. SPack("<I4", #EndPayload) .. SPack("<I4", 0) .. EndPayload
	local Header = RbxMagic .. SPack("<I4", Toc) .. SPack("<I4", Na) .. SPack("<I4", 0) .. SPack("<I4", 0)
	local Fp = 0
	local Final = TCreate(5 + Ic + Pcc)
	Fp += 1
	Final[Fp] = Header
	if MetaChunk then
		Fp += 1
		Final[Fp] = MetaChunk
	end
	if SstrChunk then
		Fp += 1
		Final[Fp] = SstrChunk
	end
	for I = 1, Ic do
		Fp += 1
		Final[Fp] = InstChunks[I]
	end
	if SigChunks then
		for _, Chunk in IPairs(SigChunks) do
			if Chunk.Name == "HASH" then
				Fp += 1
				Final[Fp] = MakeChunk(Chunk.Name, Chunk.Payload, UseZstd, CompressionLevel)
			end
		end
	end
	for I = 1, Pcc do
		Fp += 1
		Final[Fp] = PropChunks[I]
	end
	Fp += 1
	Final[Fp] = PrntChunk
	if SigChunks then
		for _, Chunk in IPairs(SigChunks) do
			if Chunk.Name ~= "HASH" then
				Fp += 1
				Final[Fp] = Chunk.Name .. SPack("<I4", 0) .. SPack("<I4", #Chunk.Payload) .. SPack("<I4", 0) .. Chunk.Payload
			end
		end
	end
	Fp += 1
	Final[Fp] = EndChunk
	return TConcat(Final)
end

local EscapedTypes = {
	[0x02] = true, [0x03] = true, [0x04] = true, [0x05] = true, [0x0B] = true, [0x12] = true,
	[0x15] = true, [0x16] = true, [0x17] = true, [0x1B] = true, [0x1C] = true, [0x21] = true,
}

local function SerializeXml(Roots, SharedStrs, SharedKeys, SigChunks, Meta)
	local Lc = 0
	local Lines = {}
	Lc += 1
	Lines[Lc] = '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime"'
		.. ' xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"'
		.. ' xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd"'
		.. ' xmlns:roblox="http://www.roblox.com/roblox"'
		.. ' version="4">'
	if SigChunks then
		for _, Chunk in IPairs(SigChunks) do
			if Chunk.Entries then
				local Ids = TCreate(#Chunk.Entries)
				for I, E in IPairs(Chunk.Entries) do
					Ids[I] = ToString(E.PublicKeyId)
				end
				Lc += 1
				local Warning = Chunk.EntriesVerified and "" or "  [WARNING: entry layout did not round-trip -- raw bytes preserved, do not trust these IDs]"
				Lines[Lc] = "<!-- " .. Chunk.Name .. " publicKeyIds: " .. TConcat(Ids, ", ") .. Warning .. " -->"
			end
			Lc += 1
			Lines[Lc] = "<!-- RBXSIG:" .. Chunk.Name .. ":" .. Base64Encode(Chunk.Payload) .. " -->"
		end
	end
	if Meta then
		for _, E in IPairs(Meta) do
			Lc += 1
			Lines[Lc] = '\t<Meta name="' .. XmlEscape(E.Key) .. '">' .. XmlEscape(E.Value) .. '</Meta>'
		end
	end
	local BlobKeyCache = {}
	local function GetBlobKey(Blob)
		if not BlobKeyCache[Blob] then
			BlobKeyCache[Blob] = NewBlobKey(Blob)
		end
		return BlobKeyCache[Blob]
	end
	local SharedBlobByMd5 = {}
	local function CollectSharedBlobs(Node)
		for PName, Prop in Pairs(Node.Properties) do
			if Type(Prop) == "table" and ((Prop.TypeId == 0x1C and not ContentProps[PName]) or Prop.TypeId == 0x1E3) then
				local Idx = Prop.Value
				if Type(Idx) == "number" and SharedStrs and SharedStrs[Idx] then
					local Blob = SharedStrs[Idx]
					SharedBlobByMd5[GetBlobKey(Blob)] = Blob
				end
			end
		end
		local Ch = Node.Children
		for I = 1, #Ch do
			CollectSharedBlobs(Ch[I])
		end
	end
	if SharedStrs then
		for I = 1, #Roots do
			CollectSharedBlobs(Roots[I])
		end
	end
	if Next(SharedBlobByMd5) then
		local SortedKeys = {}
		for Key in Pairs(SharedBlobByMd5) do
			SortedKeys[#SortedKeys + 1] = Key
		end
		TSort(SortedKeys)
		Lc += 1
		Lines[Lc] = "\t<SharedStrings>"
		for _, Key in IPairs(SortedKeys) do
			local Blob = SharedBlobByMd5[Key]
			local KeyB64 = Base64Encode(Key)
			local BlobB64 = Base64Encode(Blob)
			local Nb = #BlobB64
			local Wc = 0
			local Wrapped = TCreate(MCeil(Nb / 76))
			for I = 1, Nb, 76 do
				Wc += 1
				Wrapped[Wc] = "\t\t\t" .. SSub(BlobB64, I, I + 75)
			end
			Lc += 1
			Lines[Lc] = '\t\t<SharedString md5="' .. KeyB64 .. '">'
			Lc += 1
			Lines[Lc] = TConcat(Wrapped, "\n")
			Lc += 1
			Lines[Lc] = "\t\t</SharedString>"
		end
		Lc += 1
		Lines[Lc] = "\t</SharedStrings>"
	end
	local TabCache = TCreate(8)
	for D = 0, 7 do
		TabCache[D] = SRep("\t", D)
	end
	local function GetTab(D)
		return TabCache[D] or SRep("\t", D)
	end
	local Prefix = Converter.ReferentPrefix
	local WStack = {}
	local WDepth = {}
	local Wsp = 0
	for Ri = #Roots, 1, -1 do
		Wsp += 1
		WStack[Wsp] = Roots[Ri]
		WDepth[Wsp] = 1
	end
	while Wsp > 0 do
		local Node = WStack[Wsp]
		local Indent = WDepth[Wsp]
		Wsp -= 1
		if Type(Node) == "string" then
			Lc += 1
			Lines[Lc] = Node
		else
			local Tab = GetTab(Indent)
			local Tab1 = GetTab(Indent + 1)
			local Tab2 = GetTab(Indent + 2)
			Lc += 1
			Lines[Lc] = Tab .. '<Item class="' .. XmlEscape(Node.ClassName) .. '" referent="' .. Prefix .. Node.Referent .. '">'
			Lc += 1
			Lines[Lc] = Tab1 .. "<Properties>"
			local NodeProps = Node.Properties
			local PNames = {}
			local Pnc = 0
			for PName in Pairs(NodeProps) do
				Pnc += 1
				PNames[Pnc] = PName
			end
			if Pnc > 1 then
				TSort(PNames)
			end
			for Pi = 1, Pnc do
				local PName = PNames[Pi]
				local Prop = NodeProps[PName]
				local TypeId, Value
				if Type(Prop) == "table" and Prop.TypeId then
					TypeId = Prop.TypeId
					Value = Prop.Value
				elseif Type(Prop) == "table" and Prop.XmlTag then
					TypeId = XmlTagToTypeId[Prop.XmlTag] or 0x01
					Value = GetType(TypeId).ReadXml(Prop.Text, Prop.Sub or {})
				else
					continue
				end
				if TypeId == 0x01 and ContentProps[PName] then
					TypeId = 0x22
				elseif TypeId == 0x1C or TypeId == 0x1E3 then
					local Idx = Type(Value) == "number" and Value or ToNumber(Value) or 0
					local Blob = SharedStrs and SharedStrs[Idx] or ""
					if ContentProps[PName] then
						TypeId = 0x22
						Value = Blob
					else
						Value = Base64Encode(GetBlobKey(Blob))
					end
				end
				local TypeInfo = GetType(TypeId)
				local Tag = TypeInfo.XmlTag
				local Inner = TypeInfo.WriteXml(Value)
				if Inner ~= nil then
					local Encoded
					if TypeId == 0x1E4 or TypeId == 0x1D then
						local Sv = ToString(Inner or "")
						Encoded = "<![CDATA[" .. (Sv:gsub("]]>", "]]]]><![CDATA[>")) .. "]]>"
					elseif TypeId == 0x01 then
						local Sv = ToString(Inner or "")
						if Sv:find("[\x00-\x08\x0B\x0C\x0E-\x1F\x7F-\xFF]") then
							Encoded = Base64Encode(Sv)
							Tag = "BinaryString"
						else
							Encoded = XmlEscape(Sv)
						end
					elseif EscapedTypes[TypeId] then
						Encoded = XmlEscape(ToString(Inner or ""))
					else
						Encoded = Inner
					end
					local ExtraAttr = TypeId == 0x1D and ' roblox:type="Bytecode"' or ""
					if TypeId == 0x1D then
						Lc += 1
						Lines[Lc] = Tab2 .. "<!-- InternalType=Bytecode (0x1D); requires InternalRbxm=true in XMLToBinary to convert back -->"
					end
					Lc += 1
					Lines[Lc] = Tab2 .. "<" .. Tag .. ' name="' .. PName .. '"' .. ExtraAttr .. ">" .. Encoded .. "</" .. Tag .. ">"
				end
			end
			Lc += 1
			Lines[Lc] = Tab1 .. "</Properties>"
			Wsp += 1
			WStack[Wsp] = Tab .. "</Item>"
			local Ch = Node.Children
			for I = #Ch, 1, -1 do
				Wsp += 1
				WStack[Wsp] = Ch[I]
				WDepth[Wsp] = Indent + 1
			end
		end
	end
	Lc += 1
	Lines[Lc] = "</roblox>"
	return TConcat(Lines, "\n")
end

function Converter.XMLToBinary(XmlString, UseZstd, InternalRbxm, CompressionLevel)
	Assert(Type(XmlString) == "string" and #XmlString > 0, "XMLToBinary: expected a non-empty XML string")
Assert((Type(CompressionLevel) == "number" and CompressionLevel % 1 == 0 and CompressionLevel >= -7 and CompressionLevel <= 22), "XMLToBinary: CompressionLevel must be an integer from -7 to 22")
	local Roots, XmlSharedStrings, SigChunks, Meta = ParseXml(XmlString)
	Assert(#Roots > 0, "XMLToBinary: no instances found in XML string")
	return SerializeBinary(Roots, XmlSharedStrings, UseZstd == true, SigChunks, InternalRbxm == true, Meta, CompressionLevel)
end

function Converter.BinaryToXML(BinaryString, InternalRbxm)
	Assert(Type(BinaryString) == "string" and #BinaryString > 0, "BinaryToXML: expected a non-empty binary string")
	local Roots, SharedStrs, SharedKeys, SigChunks, Meta = ParseBinary(BinaryString, InternalRbxm == true)
	Assert(#Roots > 0, "BinaryToXML: no instances found in binary string")
	return SerializeXml(Roots, SharedStrs, SharedKeys, SigChunks, Meta)
end

function Converter.ParseSignatureChunk(Payload)
	Assert(Type(Payload) == "string" and #Payload > 0, "ParseSignatureChunk: expected a non-empty decompressed SIGN/SIGU payload")
	local Ok, Entries = PCall(ParseSigEntries, Payload)
	if not Ok then
		return nil, false
	end
	local Ok2, Rebuilt = PCall(BuildSigEntries, Entries)
	return Entries, Ok2 and Rebuilt == Payload
end

function Converter.BuildSignatureChunk(Entries)
	Assert(Type(Entries) == "table", "BuildSignatureChunk: expected an array of {PublicKeyId, Signature} entries")
	for I, E in IPairs(Entries) do
		Assert(Type(E.PublicKeyId) == "number", ("BuildSignatureChunk: Entries[%d].PublicKeyId must be a number"):format(I))
		Assert(Type(E.Signature) == "string", ("BuildSignatureChunk: Entries[%d].Signature must be a string"):format(I))
	end
	return BuildSigEntries(Entries)
end

local FolderItem = '<Item class="Folder"'
local ServiceReplace = {Terrain = FolderItem}
for Name in Pairs(ServiceClasses) do
	ServiceReplace[Name] = FolderItem
end

local function DecodeChunkPayload(Input, DataPos, CLen, ULen)
	if CLen == 0 then
		return SSub(Input, DataPos, DataPos + ULen - 1), false
	end
	local Raw = SSub(Input, DataPos, DataPos + CLen - 1)
	if SSub(Raw, 1, 4) == ZstdMagic then
		local Ok, Result = PCall(ZstdDecompress, Raw)
		return Ok and Result or nil, true
	end
	local Ok, Result = PCall(Lz4Decompress, Raw, ULen)
	return Ok and Result or nil, false
end

function Converter.FixStudioXml(Input)
	Assert(Type(Input) == "string" and #Input > 0, "FixStudioXml: expected a non-empty string")
	if SSub(Input, 1, 16) ~= RbxMagic then
		return (Input:gsub('<Item class="([^"]*)"', ServiceReplace))
	end
	local Parts = {}
	local Pc = 0
	local HeaderSize = 32
	Pc += 1
	Parts[Pc] = SSub(Input, 1, HeaderSize)
	local Pos = HeaderSize + 1
	local N = #Input
	while Pos <= N do
		if Pos + 15 > N then
			Pc += 1
			Parts[Pc] = SSub(Input, Pos)
			break
		end
		local ChunkName = SSub(Input, Pos, Pos + 3)
		local CLen = SUnpack("<I4", Input, Pos + 4)
		local ULen = SUnpack("<I4", Input, Pos + 8)
		local DataPos = Pos + 16
		local DataSize = CLen > 0 and CLen or ULen
		local NextPos = DataPos + DataSize
		if SSub(ChunkName, 1, 3) == "END" then
			Pc += 1
			Parts[Pc] = SSub(Input, Pos)
			break
		end
		local Patched = false
		if ChunkName == "INST" then
			local Payload, ChunkIsZstd = DecodeChunkPayload(Input, DataPos, CLen, ULen)
			if Payload then
				local Sp = 1
				local TypeIdx
				TypeIdx, Sp = SUnpack("<I4", Payload, Sp)
				local CnLen
				CnLen, Sp = SUnpack("<I4", Payload, Sp)
				local ClassName = SSub(Payload, Sp, Sp + CnLen - 1)
				Sp += CnLen
				if ServiceClasses[ClassName] or ClassName == "Terrain" then
					local Rest = SSub(Payload, Sp + 1)
					local NewPayload = SPack("<I4", TypeIdx) .. SPack("<I4", 6) .. "Folder" .. "\x00" .. Rest
					Pc += 1
					Parts[Pc] = MakeChunk("INST", NewPayload, ChunkIsZstd)
					Patched = true
				end
			end
		end
		if not Patched then
			Pc += 1
			Parts[Pc] = SSub(Input, Pos, NextPos - 1)
		end
		Pos = NextPos
	end
	return TConcat(Parts)
end

function Converter.FixInternalXml(Input)
	Assert(Type(Input) == "string" and #Input > 0, "FixInternalXml: expected a non-empty string")
	if SSub(Input, 1, 16) ~= RbxMagic then
		return (Input:gsub(' roblox:type="Bytecode"', ""))
	end
	local Parts = {}
	local Pc = 0
	local HeaderSize = 32
	Pc += 1
	Parts[Pc] = SSub(Input, 1, HeaderSize)
	local Pos = HeaderSize + 1
	local N = #Input
	while Pos <= N do
		if Pos + 15 > N then
			Pc += 1
			Parts[Pc] = SSub(Input, Pos)
			break
		end
		local ChunkName = SSub(Input, Pos, Pos + 3)
		local CLen = SUnpack("<I4", Input, Pos + 4)
		local ULen = SUnpack("<I4", Input, Pos + 8)
		local DataPos = Pos + 16
		local DataSize = CLen > 0 and CLen or ULen
		local NextPos = DataPos + DataSize
		if SSub(ChunkName, 1, 3) == "END" then
			Pc += 1
			Parts[Pc] = SSub(Input, Pos)
			break
		end
		local Patched = false
		if ChunkName == "PROP" then
			local IsZstd = false
			local Raw
			local Payload
			local Head
			if CLen == 0 then
				Payload = SSub(Input, DataPos, DataPos + ULen - 1)
				Head = Payload
			else
				Raw = SSub(Input, DataPos, DataPos + CLen - 1)
				IsZstd = SSub(Raw, 1, 4) == ZstdMagic
				if IsZstd then
					local Ok, Result = PCall(ZstdDecompress, Raw)
					if Ok then
						Payload = Result
						Head = Result
					end
				else
					local Ok, Result = PCall(Lz4Decompress, Raw, ULen, 512)
					if Ok then
						Head = Result
					end
				end
			end
			if Head and #Head >= 8 then
				local _, S1 = SUnpack("<I4", Head, 1)
				local NameLen, S2 = SUnpack("<I4", Head, S1)
				local TypePos = S2 + NameLen
				if TypePos > #Head and not Payload then
					local Ok, Result = PCall(Lz4Decompress, Raw, ULen)
					if Ok then
						Payload = Result
						Head = Result
					end
				end
				if SByte(Head, TypePos) == 0x1D then
					if not Payload then
						local Ok, Result = PCall(Lz4Decompress, Raw, ULen)
						if Ok then
							Payload = Result
						end
					end
					if Payload then
						local NewPayload = SSub(Payload, 1, TypePos - 1) .. Chr[0x01] .. SSub(Payload, TypePos + 1)
						Pc += 1
						Parts[Pc] = MakeChunk("PROP", NewPayload, IsZstd)
						Patched = true
					end
				end
			end
		end
		if not Patched then
			Pc += 1
			Parts[Pc] = SSub(Input, Pos, NextPos - 1)
		end
		Pos = NextPos
	end
	return TConcat(Parts)
end

return Converter
