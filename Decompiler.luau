--!native
--!optimize 2

local cbit32arshift = bit32.arshift
local cbit32band = bit32.band
local cbit32bnot = bit32.bnot
local cbit32bor = bit32.bor
local cbit32bxor = bit32.bxor
local cbit32lshift = bit32.lshift
local cbit32rshift = bit32.rshift
local cbuffercopy = buffer.copy
local cbuffercreate = buffer.create
local cbufferfromstring = buffer.fromstring
local cbufferlen = buffer.len
local cbufferreadf32 = buffer.readf32
local cbufferreadf64 = buffer.readf64
local cbufferreadi32 = buffer.readi32
local cbufferreadstring = buffer.readstring
local cbufferreadu32 = buffer.readu32
local cbufferreadu8 = buffer.readu8
local cbuffertostring = buffer.tostring
local cbufferwriteu32 = buffer.writeu32
local cipairs = ipairs
local cmathabs = math.abs
local cmathceil = math.ceil
local cmathclamp = math.clamp
local cmathfloor = math.floor
local cmathldexp = math.ldexp
local cmathlog = math.log
local cmathlog10 = math.log10
local cmathmax = math.max
local cmathmin = math.min
local cpairs = pairs
local cselect = select
local cstringbyte = string.byte
local cstringchar = string.char
local cstringfind = string.find
local cstringformat = string.format
local cstringgsub = string.gsub
local cstringlower = string.lower
local cstringmatch = string.match
local cstringpack = string.pack
local cstringrep = string.rep
local cstringsub = string.sub
local ctableclone = table.clone
local ctableconcat = table.concat
local ctablecreate = table.create
local ctableinsert = table.insert
local ctablemove = table.move
local ctableremove = table.remove
local ctablesort = table.sort
local ctableunpack = table.unpack
local ctostring = tostring
local ctype = type
local modules = {}

modules["Strings"] = (function()
local Escapes = {
	["\a"] = "\\a",
	["\b"] = "\\b",
	["\t"] = "\\t",
	["\n"] = "\\n",
	["\v"] = "\\v",
	["\f"] = "\\f",
	["\r"] = "\\r",
	['"'] = '\\"',
	["\\"] = "\\\\",
}

for Code = 0, 255 do
	local Character = cstringchar(Code)
	if (Code < 32 or Code >= 127) and not Escapes[Character] then
		Escapes[Character] = `\\{Code}`
	end
end

local function SafeQuoteStr(Str)
	if ctype(Str) ~= "string" then
		return '"?"'
	end

	if not cstringfind(Str, "[%z\1-\31\127-\255]") then
		return cstringformat("%q", Str)
	end

	local Padded = cstringgsub(Str, '()([%z\1-\31"\\\127-\255])', function(Position, Character)
		local Following = cstringbyte(Str, Position + 1)
		local IsDigitNext = Following and Following >= 48 and Following <= 57
		local Code = cstringbyte(Character)

		if Code == 0 then
			return IsDigitNext and "\\000" or "\\0"
		end

		if IsDigitNext and (Code < 7 or (Code > 13 and Code < 32) or Code == 127) then
			return cstringformat("\\%03d", Code)
		end

		return Escapes[Character]
	end)

	return `"{Padded}"`
end

return {
	SafeQuoteStr = SafeQuoteStr,
}
end)()

modules["Opcodes"] = (function()
local NewOpcode = function(Name, Type, Number, Aux)
	return {
		Name = Name,
		Type = Type,
		Number = Number,
		Aux = Aux or false,
	}
end

local OpTableV6 = {
	NewOpcode("NOP", "none", 0x00),
	NewOpcode("BREAK", "none", 0xE3),

	NewOpcode("LOADNIL", "iA", 0xC6),

	NewOpcode("LOADB", "iABC", 0xA9),

	NewOpcode("LOADN", "iABx", 0x8C),

	NewOpcode("LOADK", "iABx", 0x6F),

	NewOpcode("MOVE", "iAB", 0x52),

	NewOpcode("GETGLOBAL", "iAC", 0x35, true),

	NewOpcode("SETGLOBAL", "iAC", 0x18, true),

	NewOpcode("GETUPVAL", "iAB", 0xFB),

	NewOpcode("SETUPVAL", "iAB", 0xDE),

	NewOpcode("CLOSEUPVALS", "iA", 0xC1),

	NewOpcode("GETIMPORT", "iABx", 0xA4, true),

	NewOpcode("GETTABLE", "iABC", 0x87),

	NewOpcode("SETTABLE", "iABC", 0x6A),

	NewOpcode("GETTABLEKS", "iABC", 0x4D, true),

	NewOpcode("SETTABLEKS", "iABC", 0x30, true),

	NewOpcode("GETTABLEN", "iABC", 0x13),

	NewOpcode("SETTABLEN", "iABC", 0xF6),

	NewOpcode("NEWCLOSURE", "iABx", 0xD9),

	NewOpcode("NAMECALL", "iABC", 0xBC, true),

	NewOpcode("CALL", "iABC", 0x9F),

	NewOpcode("RETURN", "iAB", 0x82),

	NewOpcode("JUMP", "isBx", 0x65),

	NewOpcode("JUMPBACK", "isBx", 0x48),

	NewOpcode("JUMPIF", "iAsBx", 0x2B),

	NewOpcode("JUMPIFNOT", "iAsBx", 0x0E),

	NewOpcode("JUMPIFEQ", "iAsBx", 0xF1, true),
	NewOpcode("JUMPIFLE", "iAsBx", 0xD4, true),
	NewOpcode("JUMPIFLT", "iAsBx", 0xB7, true),
	NewOpcode("JUMPIFNOTEQ", "iAsBx", 0x9A, true),
	NewOpcode("JUMPIFNOTLE", "iAsBx", 0x7D, true),
	NewOpcode("JUMPIFNOTLT", "iAsBx", 0x60, true),

	NewOpcode("ADD", "iABC", 0x43),
	NewOpcode("SUB", "iABC", 0x26),
	NewOpcode("MUL", "iABC", 0x09),
	NewOpcode("DIV", "iABC", 0xEC),
	NewOpcode("MOD", "iABC", 0xCF),
	NewOpcode("POW", "iABC", 0xB2),

	NewOpcode("ADDK", "iABC", 0x95),
	NewOpcode("SUBK", "iABC", 0x78),
	NewOpcode("MULK", "iABC", 0x5B),
	NewOpcode("DIVK", "iABC", 0x3E),
	NewOpcode("MODK", "iABC", 0x21),
	NewOpcode("POWK", "iABC", 0x04),

	NewOpcode("AND", "iABC", 0xE7),
	NewOpcode("OR", "iABC", 0xCA),

	NewOpcode("ANDK", "iABC", 0xAD),
	NewOpcode("ORK", "iABC", 0x90),

	NewOpcode("CONCAT", "iABC", 0x73),

	NewOpcode("NOT", "iAB", 0x56),
	NewOpcode("MINUS", "iAB", 0x39),
	NewOpcode("LENGTH", "iAB", 0x1C),

	NewOpcode("NEWTABLE", "iAB", 0xFF, true),

	NewOpcode("DUPTABLE", "iABx", 0xE2),

	NewOpcode("SETLIST", "iABC", 0xC5, true),

	NewOpcode("FORNPREP", "iABx", 0xA8),

	NewOpcode("FORNLOOP", "iABx", 0x8B),

	NewOpcode("FORGLOOP", "iABx", 0x6E, true),

	NewOpcode("FORGPREP_INEXT", "iAsBx", 0x51),

	NewOpcode("FORGPREP_NEXT", "iAsBx", 0x17),

	NewOpcode("NATIVECALL", "none", 0xFA),

	NewOpcode("GETVARARGS", "iAB", 0xDD),

	NewOpcode("DUPCLOSURE", "iABx", 0xC0),

	NewOpcode("PREPVARARGS", "iA", 0xA3),

	NewOpcode("LOADKX", "iA", 0x86, true),

	NewOpcode("JUMPX", "isAx", 0x69),

	NewOpcode("FASTCALL", "iAC", 0x4C),

	NewOpcode("COVERAGE", "isAx", 0x2F),

	NewOpcode("CAPTURE", "iAB", 0x12),

	NewOpcode("SUBRK", "iABC", 0xF5),
	NewOpcode("DIVRK", "iABC", 0xD8),

	NewOpcode("FASTCALL1", "iABC", 0xBB),

	NewOpcode("FASTCALL2", "iABC", 0x9E, true),

	NewOpcode("FASTCALL2K", "iABC", 0x81, true),

	NewOpcode("FASTCALL3", "iABC", 0x34, true),

	NewOpcode("FORGPREP", "iAB", 0x64),

	NewOpcode("JUMPXEQKNIL", "iAsBx", 0x47, true),
	NewOpcode("JUMPXEQKB", "iAsBx", 0x2A, true),

	NewOpcode("JUMPXEQKN", "iAsBx", 0x0D, true),
	NewOpcode("JUMPXEQKS", "iAsBx", 0xF0, true),

	NewOpcode("IDIV", "iABC", 0xD3),

	NewOpcode("IDIVK", "iABC", 0xB6),
}

local function Without(Source, Excluded)
	local Result = ctablecreate(#Source)
	for _, Opcode in Source do
		if not Excluded[Opcode.Name] then
			ctableinsert(Result, Opcode)
		end
	end
	return Result
end

local function Extend(Source, Additions)
	local Result = ctableclone(Source)
	for _, Addition in Additions do
		ctableinsert(Result, NewOpcode(ctableunpack(Addition)))
	end
	return Result
end

local OpTableV5 = Without(OpTableV6, { FASTCALL3 = true })
local OpTableV4 = Without(OpTableV5, { SUBRK = true, DIVRK = true })
local OpTableV3 = Without(OpTableV4, { IDIV = true, IDIVK = true })

local OpTableV9 = Extend(OpTableV6, {
	{ "GETUDATAKS", "iABC", 0x99, true },
	{ "SETUDATAKS", "iABC", 0x7C, true },
	{ "NAMECALLUDATA", "iABC", 0x5F, true },
})

local OpTableV10 = Extend(OpTableV9, { { "NEWCLASSMEMBER", "iABC", 0x42, true } })

local OpTableV11 = Extend(OpTableV10, {
	{ "CALLFB", "iABC", 0x25, true },
	{ "CMPPROTO", "iAsBx", 0x08, true },
})

local OpTableV14 = Extend(OpTableV11, { { "FASTPCALL", "iAC", 0xEB } })

local OpTableV100 = Extend(OpTableV14, {
	{ "NEWCLASS", "iABC", 0xCE, true },
	{ "CONSTRUCT", "iABC", 0xB1, true },
	{ "FINCONSTRUCT", "iABC", 0x94 },
	{ "GETPRIVATEFIELD", "iABC", 0x77, true },
	{ "SETPRIVATEFIELD", "iABC", 0x5A, true },
})

local OpInfoMaps = {}

local OpTableVersionMap = {
	[100] = OpTableV100,
	[14] = OpTableV14,
	[13] = OpTableV11,
	[12] = OpTableV11,
	[11] = OpTableV11,
	[10] = OpTableV10,
	[9] = OpTableV9,
	[8] = OpTableV9,
	[7] = OpTableV6,
	[6] = OpTableV6,
	[5] = OpTableV5,
	[4] = OpTableV4,
	[3] = OpTableV3,
}

return {
	NewOpcode = NewOpcode,
	OpInfoMaps = OpInfoMaps,
	OpTableV100 = OpTableV100,
	OpTableVersionMap = OpTableVersionMap,
}
end)()

modules["Builtins"] = (function()
local BuiltInFunctionsMap = {
	[0] = "none",
	[1] = "assert",
	[2] = "math.abs",
	[3] = "math.acos",
	[4] = "math.asin",
	[5] = "math.atan2",
	[6] = "math.atan",
	[7] = "math.ceil",
	[8] = "math.cosh",
	[9] = "math.cos",
	[10] = "math.deg",
	[11] = "math.exp",
	[12] = "math.floor",
	[13] = "math.fmod",
	[14] = "math.frexp",
	[15] = "math.ldexp",
	[16] = "math.log10",
	[17] = "math.log",
	[18] = "math.max",
	[19] = "math.min",
	[20] = "math.modf",
	[21] = "math.pow",
	[22] = "math.rad",
	[23] = "math.sinh",
	[24] = "math.sin",
	[25] = "math.sqrt",
	[26] = "math.tanh",
	[27] = "math.tan",
	[28] = "bit32.arshift",
	[29] = "bit32.band",
	[30] = "bit32.bnot",
	[31] = "bit32.bor",
	[32] = "bit32.bxor",
	[33] = "bit32.btest",
	[34] = "bit32.extract",
	[35] = "bit32.lrotate",
	[36] = "bit32.lshift",
	[37] = "bit32.replace",
	[38] = "bit32.rrotate",
	[39] = "bit32.rshift",
	[40] = "type",
	[41] = "string.byte",
	[42] = "string.char",
	[43] = "string.len",
	[44] = "typeof",
	[45] = "string.sub",
	[46] = "math.clamp",
	[47] = "math.sign",
	[48] = "math.round",
	[49] = "rawset",
	[50] = "rawget",
	[51] = "rawequal",
	[52] = "table.insert",
	[53] = "table.unpack",
	[54] = "vector",
	[55] = "bit32.countlz",
	[56] = "bit32.countrz",
	[57] = "select",
	[58] = "rawlen",
	[59] = "bit32.extractk",
	[60] = "getmetatable",
	[61] = "setmetatable",
	[62] = "tonumber",
	[63] = "tostring",
	[64] = "bit32.byteswap",
	[65] = "buffer.readi8",
	[66] = "buffer.readu8",
	[67] = "buffer.writeu8",
	[68] = "buffer.readi16",
	[69] = "buffer.readu16",
	[70] = "buffer.writeu16",
	[71] = "buffer.readi32",
	[72] = "buffer.readu32",
	[73] = "buffer.writeu32",
	[74] = "buffer.readf32",
	[75] = "buffer.writef32",
	[76] = "buffer.readf64",
	[77] = "buffer.writef64",
	[78] = "vector.magnitude",
	[79] = "vector.normalize",
	[80] = "vector.cross",
	[81] = "vector.dot",
	[82] = "vector.floor",
	[83] = "vector.ceil",
	[84] = "vector.abs",
	[85] = "vector.sign",
	[86] = "vector.clamp",
	[87] = "vector.min",
	[88] = "vector.max",
	[89] = "math.lerp",
	[90] = "vector.lerp",
	[91] = "math.isnan",
	[92] = "math.isinf",
	[93] = "math.isfinite",
	[94] = "integer.create",
	[95] = "integer.tonumber",
	[96] = "integer.neg",
	[97] = "integer.add",
	[98] = "integer.sub",
	[99] = "integer.mul",
	[100] = "integer.div",
	[101] = "integer.min",
	[102] = "integer.max",
	[103] = "integer.rem",
	[104] = "integer.idiv",
	[105] = "integer.udiv",
	[106] = "integer.urem",
	[107] = "integer.mod",
	[108] = "integer.clamp",
	[109] = "integer.band",
	[110] = "integer.bor",
	[111] = "integer.bnot",
	[112] = "integer.bxor",
	[113] = "integer.lt",
	[114] = "integer.le",
	[115] = "integer.ult",
	[116] = "integer.ule",
	[117] = "integer.gt",
	[118] = "integer.ge",
	[119] = "integer.ugt",
	[120] = "integer.uge",
	[121] = "integer.lshift",
	[122] = "integer.rshift",
	[123] = "integer.arshift",
	[124] = "integer.lrotate",
	[125] = "integer.rrotate",
	[126] = "integer.extract",
	[127] = "integer.btest",
	[128] = "integer.countrz",
	[129] = "integer.countlz",
	[130] = "integer.bswap",
	[131] = "buffer.readinteger",
	[132] = "buffer.writeinteger",
	[133] = "table.create",
	[134] = "table.clear",
	[135] = "buffer.readvectorf32x2",
	[136] = "buffer.readvectorf32x3",
	[137] = "buffer.readvectorf32x4",
	[138] = "buffer.writevectorf32x2",
	[139] = "buffer.writevectorf32x3",
	[140] = "buffer.writevectorf32x4",
}

return {
	BuiltInFunctionsMap = BuiltInFunctionsMap,
}
end)()

modules["Constants"] = (function()
local Constants = {}

local LbcConstantBoolean = 1
local LbcConstantNumber = 2
local LbcConstantString = 3
local LbcConstantImport = 4
local LbcConstantTable = 5
local LbcConstantClosure = 6
local LbcConstantVector = 7
local LbcConstantTableWithConstants = 8
local LbcConstantInteger = 9
local LbcConstantClassShape = 10
local LbcConstantVectorDouble = 11
local LbcVersionMin = 3
Constants.LbcVersionMax = 14
local LbcVersionClasses = 100
Constants.LbcConstantBoolean = LbcConstantBoolean
Constants.LbcConstantClassShape = LbcConstantClassShape
Constants.LbcConstantClosure = LbcConstantClosure
Constants.LbcConstantImport = LbcConstantImport
Constants.LbcConstantInteger = LbcConstantInteger
Constants.LbcConstantNumber = LbcConstantNumber
Constants.LbcConstantString = LbcConstantString
Constants.LbcConstantTable = LbcConstantTable
Constants.LbcConstantTableWithConstants = LbcConstantTableWithConstants
Constants.LbcConstantVector = LbcConstantVector
Constants.LbcConstantVectorDouble = LbcConstantVectorDouble
Constants.LbcVersionClasses = LbcVersionClasses
Constants.LbcVersionMin = LbcVersionMin
return Constants
end)()

modules["BytecodeUpdater"] = (function()
local Builtins = modules["Builtins"]
local Constants = modules["Constants"]
local Opcodes = modules["Opcodes"]

local BuiltInFunctionsMap = Builtins.BuiltInFunctionsMap
local LbcConstantVectorDouble = Constants.LbcConstantVectorDouble
local NewOpcode = Opcodes.NewOpcode
local OpTableV100 = Opcodes.OpTableV100
local OpTableVersionMap = Opcodes.OpTableVersionMap

local BytecodeUpdateStatus = {
	Source = "builtin",
	Applied = false,
	Docs = {},
	AddedOpcodes = {},
	Warnings = {},
	HandWritten = {},
	Fingerprints = {},
}

local OpcodeMult = 227
local OriginalVersionMax = Constants.LbcVersionMax
local MaxBytes = 524288

local BuiltinNamespaces =
	{ math = true, bit32 = true, string = true, table = true, buffer = true, vector = true, integer = true }

local KnownConstantMaxId = LbcConstantVectorDouble
local Cfg

if ctype(getgenv) == "function" then
	local Ok, Env = pcall(getgenv)
	if Ok and ctype(Env) == "table" then
		Cfg = Env.NEX_BytecodeUpdate
	end
end

if ctype(Cfg) ~= "table" then
	Cfg = {}
end

BytecodeUpdateStatus.Quiet = Cfg.Quiet and true or false
BytecodeUpdateStatus.LoaderVersionMax = OriginalVersionMax

local function Log(Msg)
	if Cfg.Quiet then
		return
	end
	pcall(warn or print, "[Decompiler] " .. Msg)
end

local function Fetch(Url)
	local Attempts = {
		function()
			return game:HttpGet(Url)
		end,
		function()
			local Reg = request({ Url = Url, Method = "GET" })
			return Reg and Reg.StatusCode == 200 and Reg.Body
		end,
		function()
			local Reg = http_request({ Url = Url, Method = "GET" })
			return Reg and Reg.StatusCode == 200 and Reg.Body
		end,
		function()
			return game:GetService("HttpService"):GetAsync(Url)
		end,
	}
	for _, Attempt in cipairs(Attempts) do
		local Ok, Body = pcall(Attempt)
		if Ok and ctype(Body) == "string" and #Body > 0 then
			return Body
		end
	end
	return nil
end

local function Lines(Text)
	local Out = {}
	for Line in (Text .. "\n"):gmatch("(.-)\r?\n") do
		Out[#Out + 1] = Line
	end
	return Out
end

local function ParseCases(Text, Signature, Anchor)
	local Start = ctype(Text) == "string" and Text:find(Signature, 1, true)
	local Stop = Start and Text:find("return", Start, true)
	if not Stop then
		return nil
	end
	local Set = {}
	for Name in Text:sub(Start, Stop):gmatch("case%s+LOP_([%u%d_]+)") do
		Set[Name] = true
	end
	return Set[Anchor] and Set or nil
end

local function InferType(Func, Name, Jumps)
	if Func.E then
		return "isAx"
	end
	if Jumps and Jumps[Name] then
		return Func.A and "iAsBx" or "isBx"
	end
	if Func.D then
		if Jumps then
			return "iABx"
		end
		return Func.A and "iAsBx" or "isBx"
	end
	local Key = (Func.A and "A" or "") .. (Func.B and "B" or "") .. (Func.C and "C" or "")
	if Key == "A" then
		return "iA"
	elseif Key == "AB" then
		return "iAB"
	elseif Key == "AC" then
		return "iAC"
	end
	return Key ~= "" and "iABC" or "none"
end

local function ParseOpcodes(Body)
	local Ops, Block, LastComment = {}, nil, false
	for _, Line in cipairs(Lines(Body)) do
		local Str = Line:match("^%s*(.-)%s*$")
		if Str:sub(1, 2) == "//" then
			if not LastComment or not Block then
				Block = { aux = false, fields = {} }
			end
			LastComment = true
			if Str:find("^//%s*AUX%f[%W]") or Str:find("^//%s*NOTE:.*%f[%w]AUX%f[%W]") then
				Block.aux = true
			end
			local Label, Rest = Str:match("^//%s*([%u%d_, ]+):%s*(.*)$")
			if Label then
				if Label == "AUX" then
					Block.fields.AUX = Block.fields.AUX or Rest
				elseif Label:find("^[ABCDE]$") then
					Block.fields[Label] = Rest
				elseif Label ~= "NOTE" and not Block.desc then
					Block.desc = Rest
				end
			end
		else
			LastComment = false
			local Name = Str:match("^LOP_([%u%d_]+)")
			if Name then
				Ops[#Ops + 1] = { name = Name, block = Block or { aux = false, fields = {} } }
			end
		end
	end
	return Ops
end

local function BuiltinName(Count)
	if Count == "NONE" then
		return "none"
	end
	if Count == "SELECT_VARARG" then
		return "select"
	end
	local Head, Rest = Count:match("^([%u%d]+)_(.+)$")
	if Head and BuiltinNamespaces[Head:lower()] then
		return Head:lower() .. "." .. Rest:lower()
	end
	return Count:lower()
end

local function ParseHeader(Text, Utils)
	local _, Oe = Text:find("enum%s+LuauOpcode%s*{")
	if not Oe then
		return nil, "enum LuauOpcode not found"
	end
	local Oend = Text:find("LOP__COUNT", Oe, true)
	if not Oend then
		return nil, "LOP__COUNT not found"
	end
	local RawOps = ParseOpcodes(Text:sub(Oe + 1, Oend - 1))

	local function Num(Name)
		return tonumber(Text:match("%f[%w_]" .. Name .. "%s*=%s*(%d+)"))
	end

	local Since = {}
	for Ver, Rest in Text:gmatch("//%s*Version%s+(%d+):%s*([^\n]*)") do
		if Rest:find("Adds", 1, true) then
			for Tok in Rest:gmatch("%f[%w_](%u[%u%d_]+)%f[^%w_]") do
				Since[Tok] = Since[Tok] or tonumber(Ver)
			end
		end
	end

	local Lengths = ParseCases(Utils, "getOpLength(LuauOpcode", "GETIMPORT")
	local Jumps = ParseCases(Utils, "isJumpD(LuauOpcode", "JUMP")

	local Opcodes2 = {}
	for Index, Reg in cipairs(RawOps) do
		local Func = Reg.block.fields
		local Aux = Reg.block.aux
		if Lengths then
			Aux = Lengths[Reg.name] == true
		end
		Opcodes2[Index] = {
			Name = Reg.name,
			Number = ((Index - 1) * OpcodeMult) % 256,
			Type = InferType(Func, Reg.name, Jumps),
			Aux = Aux,
			Since = Since[Reg.name] or 3,
			Desc = Reg.block.desc or "",
			Fields = Func,
		}
	end

	local Builtins2 = {}
	local _, Be = Text:find("enum%s+LuauBuiltinFunction%s*{")
	if Be then
		local Bend = Text:find("};", Be, true) or #Text
		local Id = 0
		for _, Line in cipairs(Lines(Text:sub(Be + 1, Bend))) do
			local Count = Line:match("^%s*LBF_([%u%d_]+)")
			if Count then
				local Explicit = Line:match("=%s*(%d+)")
				if Explicit then
					Id = tonumber(Explicit)
				end
				Builtins2[Id] = BuiltinName(Count)
				Id = Id + 1
			end
		end
	end

	local UnknownConstants = {}
	local Cs = Text:find("LBC_CONSTANT_NIL", 1, true)
	local Ce = Cs and Text:find("LBC_CONSTANT__COUNT", Cs, true)
	if Cs and Ce then
		local Id = 0
		for Count in Text:sub(Cs, Ce - 1):gmatch("LBC_CONSTANT_([%u%d_]+)") do
			if Id > KnownConstantMaxId then
				UnknownConstants[#UnknownConstants + 1] = Count .. "=" .. Id
			end
			Id = Id + 1
		end
	end

	return {
		VersionMin = Num("LBC_VERSION_MIN"),
		VersionMax = Num("LBC_VERSION_MAX"),
		Opcodes = Opcodes2,
		Builtins = Builtins2,
		UnknownConstants = UnknownConstants,
		ExactLengths = Lengths ~= nil,
	}
end

local function IsInt(Count, Lo, Hi)
	return ctype(Count) == "number" and Count == cmathfloor(Count) and Count >= Lo and Count <= Hi
end

local function Validate(Data)
	if not IsInt(Data.VersionMax, 3, 126) then
		return false, "could not read LBC_VERSION_MAX"
	end
	if #Data.Opcodes < 50 or #Data.Opcodes > 256 then
		return false, "implausible opcode count " .. #Data.Opcodes
	end
	local SeenName, SeenNum = {}, {}
	for _, Op in cipairs(Data.Opcodes) do
		if SeenName[Op.Name] or SeenNum[Op.Number] then
			return false, "duplicate opcode " .. Op.Name
		end
		SeenName[Op.Name], SeenNum[Op.Number] = true, true
	end
	return true
end

local function Fingerprint(Doc)
	local Parts = { Doc.Desc or "" }
	for _, Local in cipairs({ "A", "B", "C", "D", "E", "AUX" }) do
		Parts[#Parts + 1] = Local .. "=" .. ((Doc.Fields and Doc.Fields[Local]) or "")
	end
	local Text = (ctableconcat(Parts, "|"):gsub("%s+", " "))
	local Hash = 5381
	for Key = 1, #Text do
		Hash = (Hash * 131 + Text:byte(Key)) % 4294967296
	end
	return Hash
end

local function CopyList(Tag)
	local Item = ctablecreate(#Tag + 8)
	for Index = 1, #Tag do
		Item[Index] = Tag[Index]
	end
	return Item
end

local function Apply(Data)
	local Known, UsedNumbers = {}, {}
	for _, Op in cipairs(OpTableV100) do
		Known[Op.Name] = Op
		UsedNumbers[Op.Number] = Op.Name
	end
	for _, Op in cipairs(Data.Opcodes) do
		local Key = Known[Op.Name]
		if Key and Key.Number ~= Op.Number then
			return false,
				"opcode " .. Op.Name .. " has a different byte value (header is for a different opcode layout)"
		end
	end
	local AuxMismatch = {}
	for _, Op in cipairs(Data.Opcodes) do
		local Key = Known[Op.Name]
		if Key and (Key.Aux and true or false) ~= Op.Aux then
			AuxMismatch[#AuxMismatch + 1] = Op.Name
		end
	end
	local Added = {}
	for _, Op in cipairs(Data.Opcodes) do
		if not Known[Op.Name] then
			if UsedNumbers[Op.Number] then
				return false, "new opcode " .. Op.Name .. " collides with " .. UsedNumbers[Op.Number]
			end
			UsedNumbers[Op.Number] = Op.Name
			Added[#Added + 1] = Op
		end
	end

	local Copies, OldMax = {}, 0
	for Value, Tag in cpairs(OpTableVersionMap) do
		Copies[Value] = CopyList(Tag)
		if Value < 100 and Value > OldMax then
			OldMax = Value
		end
	end
	for Value = OldMax + 1, Data.VersionMax do
		Copies[Value] = CopyList(Copies[Value - 1])
	end
	for Value, Tag in cpairs(Copies) do
		for _, Op in cipairs(Added) do
			if Value >= Op.Since and (Op.Since < 100 or Value >= 100) then
				Tag[#Tag + 1] = NewOpcode(Op.Name, Op.Type, Op.Number, Op.Aux)
			end
		end
	end
	for Value, Tag in cpairs(Copies) do
		OpTableVersionMap[Value] = Tag
	end
	if Data.VersionMax > Constants.LbcVersionMax then
		Constants.LbcVersionMax = Data.VersionMax
	end

	local Stale = {}
	for Id, Name in cpairs(BuiltInFunctionsMap) do
		if Data.Builtins[Id] == nil then
			Stale[#Stale + 1] = Id
		end
	end
	ctablesort(Stale)
	for Key, Id in cipairs(Stale) do
		Stale[Key] = Id .. ":" .. ctostring(BuiltInFunctionsMap[Id])
	end
	local NextByte = 0
	for Id, Name in cpairs(Data.Builtins) do
		if BuiltInFunctionsMap[Id] == nil then
			BuiltInFunctionsMap[Id] = Name
			NextByte = NextByte + 1
		end
	end

	local Names, Docs, Fps = {}, {}, {}
	for Index, Op in cipairs(Added) do
		Names[Index] = Op.Name
	end
	for _, Op in cipairs(Data.Opcodes) do
		Docs[Op.Name] = { Desc = Op.Desc, Fields = Op.Fields, Aux = Op.Aux }
		Fps[Op.Name] = Fingerprint(Op)
	end
	local Warnings = {}
	if not Data.ExactLengths then
		Warnings[#Warnings + 1] = "BytecodeUtils.h unavailable, instruction lengths were guessed from comments"
	end
	if #AuxMismatch > 0 then
		Warnings[#Warnings + 1] = "instruction length differs from built-in: " .. ctableconcat(AuxMismatch, ", ")
	end
	if #Names > 0 then
		Warnings[#Warnings + 1] = "new opcodes are recognized but need handlers: " .. ctableconcat(Names, ", ")
	end
	if Data.VersionMax > BytecodeUpdateStatus.LoaderVersionMax then
		Warnings[#Warnings + 1] = "new bytecode version " .. Data.VersionMax .. " may need loader changes"
	end
	if #Data.UnknownConstants > 0 then
		Warnings[#Warnings + 1] = "new constant types need manual support: "
			.. ctableconcat(Data.UnknownConstants, ", ")
	end
	return true,
		{
			AddedOpcodes = Names,
			AddedBuiltins = NextByte,
			Docs = Docs,
			Warnings = Warnings,
			Fingerprints = Fps,
			AuxMismatch = AuxMismatch,
			StaleBuiltins = Stale,
			UnknownConstants = Data.UnknownConstants,
			HeaderVersionMax = Data.VersionMax,
		ExactLengths = Data.ExactLengths,
		}
end

local function TryText(Text, Utils, Label)
	if ctype(Text) ~= "string" then
		return false, "no data"
	end
	if #Text > MaxBytes then
		return false, "header too large"
	end
	if Cfg.ExpectedSha256 then
		local Hashfn = ctype(crypt) == "table" and crypt.hash
		if ctype(Hashfn) ~= "function" then
			return false, "ExpectedSha256 set but no crypt.hash available"
		end
		local Ok, Hash = pcall(Hashfn, Text, "sha256")
		if not Ok or ctostring(Hash):lower() ~= ctostring(Cfg.ExpectedSha256):lower() then
			return false, "hash mismatch"
		end
	end
	local Data, Perr = ParseHeader(Text, Utils)
	if not Data then
		return false, "parse: " .. ctostring(Perr)
	end
	local Valid, Vwhy = Validate(Data)
	if not Valid then
		return false, "invalid (" .. Vwhy .. ")"
	end
	local Applied, Info = Apply(Data)
	if not Applied then
		return false, Info
	end
	Info.Source, Info.Applied, Info.VersionMax = Label, true, Constants.LbcVersionMax
	return true, Info
end

local function ReadCache(Path)
	if ctype(isfile) ~= "function" or ctype(readfile) ~= "function" then
		return nil
	end
	local Ok, Text = pcall(function()
		return isfile(Path) and readfile(Path)
	end)
	return Ok and Text or nil
end

local function Run()
	if Cfg.Enabled == false then
		BytecodeUpdateStatus.Source = "disabled"
		return
	end
	local Base = "https://raw.githubusercontent.com/luau-lang/luau/"
		.. ctostring(Cfg.Ref or "master")
		.. "/Common/include/Luau/"
	local Candidates = {}
	if ctype(Cfg.Source) == "string" then
		Candidates[1] = { Cfg.Source, "inline", Cfg.UtilsSource }
	else
		local Utils = Cfg.UtilsSource
		if not Utils and (Cfg.UtilsUrl or not Cfg.Url) then
			Utils = Fetch(Cfg.UtilsUrl or Base .. "BytecodeUtils.h")
		end
		Candidates[1] = { Fetch(Cfg.Url or Base .. "Bytecode.h"), "remote", Utils }
		local Cached = ReadCache("NEX_Bytecode.h.cache")
		if Cached then
			Candidates[2] = { Cached, "cache", ReadCache("NEX_BytecodeUtils.h.cache") }
		end
	end
	local LastErr
	for _, Item in cipairs(Candidates) do
		if Item[1] then
			local Ok, Info = TryText(Item[1], Item[3], Item[2])
			if Ok then
				for Key, Value in cpairs(Info) do
					BytecodeUpdateStatus[Key] = Value
				end
				if Item[2] == "remote" and ctype(writefile) == "function" then
					pcall(writefile, "NEX_Bytecode.h.cache", Item[1])
					pcall(writefile, "NEX_BytecodeUtils.h.cache", Item[3] or "")
				end
				Log(
					cstringformat(
						"bytecode tables updated from %s: max version %d, +%d opcodes, +%d builtins",
						Item[2],
						Constants.LbcVersionMax,
						#Info.AddedOpcodes,
						Info.AddedBuiltins
					)
				)
				for _, Word in cipairs(Info.Warnings) do
					Log("warning: " .. Word)
				end
				return
			end
			LastErr = Item[2] .. ": " .. ctostring(Info)
		end
	end
	BytecodeUpdateStatus.Error = LastErr or "no update source reachable"
	if LastErr then
		Log("update skipped, using built-in tables (" .. LastErr .. ")")
	end
end

local Ok, Err = pcall(Run)

if not Ok then
	BytecodeUpdateStatus.Error = ctostring(Err)
end

return {
	BytecodeUpdateStatus = BytecodeUpdateStatus,
}
end)()

modules["OpcodeMaps"] = (function()
local BytecodeUpdater = modules["BytecodeUpdater"]
local Opcodes = modules["Opcodes"]

local OpInfoMaps = Opcodes.OpInfoMaps
local OpTableVersionMap = Opcodes.OpTableVersionMap

for Version, OpTable in cpairs(OpTableVersionMap) do
	local Map = {}

	for Index = 1, #OpTable do
		local Info = OpTable[Index]

		if Map[Info.Number] then
			error(
				cstringformat(
					"Duplicate opcode byte 0x%02X for %s and %s in version %d",
					Info.Number,
					Map[Info.Number].Name,
					Info.Name,
					Version
				)
			)
		end
		Map[Info.Number] = Info
	end

	OpInfoMaps[Version] = Map
end

local InvSrc = "Invalid source index"
local AnonFn = "anonymous_function_"
local InvPart = "InvalidImportPart"

return {
	AnonFn = AnonFn,
	InvPart = InvPart,
	InvSrc = InvSrc,
}
end)()

modules["OpcodeHandlers"] = (function()
local Builtins = modules["Builtins"]
local BytecodeUpdater = modules["BytecodeUpdater"]
local Constants = modules["Constants"]
local OpcodeMaps = modules["OpcodeMaps"]
local Opcodes = modules["Opcodes"]
local Strings = modules["Strings"]

local BuiltInFunctionsMap = Builtins.BuiltInFunctionsMap
local BytecodeUpdateStatus = BytecodeUpdater.BytecodeUpdateStatus
local LbcConstantClassShape = Constants.LbcConstantClassShape
local LbcConstantInteger = Constants.LbcConstantInteger
local LbcConstantString = Constants.LbcConstantString
local LbcConstantTableWithConstants = Constants.LbcConstantTableWithConstants
local LbcConstantVector = Constants.LbcConstantVector
local LbcConstantVectorDouble = Constants.LbcConstantVectorDouble
local AnonFn = OpcodeMaps.AnonFn
local InvPart = OpcodeMaps.InvPart
local InvSrc = OpcodeMaps.InvSrc
local OpInfoMaps = Opcodes.OpInfoMaps
local SafeQuoteStr = Strings.SafeQuoteStr

local OpcodeHandlerMaps = {}
local Handlers2 = {}

local KToStr = function(Constant)
	if not Constant then
		return "Invalid"
	end

	local Value = Constant.Value

	if Constant.Type == 3 then
		return SafeQuoteStr(Value)
	end

	if Constant.Type == LbcConstantInteger then
		return cstringformat("%d", Value)
	end

	if Constant.Type == LbcConstantTableWithConstants then
		return "{...}"
	end

	if Constant.Type == LbcConstantClassShape then
		return "{-- class shape}"
	end

	if Constant.Type == LbcConstantVector or Constant.Type == LbcConstantVectorDouble then
		local V = Constant.Value
		return cstringformat("Vector3.new(%s, %s, %s)", ctostring(V[1]), ctostring(V[2]), ctostring(V[3]))
	end

	return ctostring(Value)
end

Handlers2.NOP = function(I)
	return "", "-- do nothing (no-op / NOP)"
end

Handlers2.BREAK = function(I)
	return "", "-- break"
end

Handlers2.COVERAGE = function(Instruction)
	local RegE = Instruction.SAx or 0
	return cstringformat("%d", RegE),
		cstringformat("-- coverage counter: this instruction has executed %d time(s)", RegE)
end

Handlers2.NATIVECALL = function(I)
	return "", "-- start executing this function in native code (runtime pseudo-instruction)"
end

Handlers2.PREPVARARGS = function(Instruction)
	local RegA = Instruction.A

	if RegA > 0 then
		return RegA, "-- Prepare for " .. ctostring(RegA - 1) .. " variables as ..."
	end

	return RegA, "-- Prepare for any number (top) of variables as ..."
end

Handlers2.GETVARARGS = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B

	if RegB == 0 then
		return cstringformat("%d, %d", RegA, RegB),
			cstringformat("var%d, ... = ... -- Load all remaining variables", RegA)
	end

	local VariableCount = RegB - 1

	if VariableCount == 0 then
		return cstringformat("%d, %d", RegA, RegB), "-- GETVARARGS (0 variables)"
	end

	local VarList = ctablecreate(VariableCount)

	for Index = 0, VariableCount - 1 do
		VarList[#VarList + 1] = "var" .. ctostring(RegA + Index)
	end

	local VarString = ctableconcat(VarList, ", ")
	local Plural = VariableCount == 1 and "" or "s"

	return cstringformat("%d, %d", RegA, RegB),
		cstringformat("%s = ... -- Load %d variable%s", VarString, VariableCount, Plural)
end

Handlers2.LOADNIL = function(Instruction)
	local RegA = Instruction.A

	return RegA, cstringformat("var%d = nil", RegA)
end

Handlers2.LOADB = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B
	local Compiler = Instruction.C
	local CodeIndex = Instruction.CodeIndex
	local Comment = cstringformat("var%d = %s", RegA, ctostring(RegB ~= 0))

	if Compiler ~= 0 then
		Comment = Comment .. " -- goto [" .. ctostring(CodeIndex + 1 + Compiler) .. "]"
	end

	return cstringformat("%d, %d, %d", RegA, RegB, Compiler), Comment
end

Handlers2.LOADN = function(Instruction)
	local RegA = Instruction.A
	local Bx = Instruction.Bx
	local SignedBx = Bx >= 0x8000 and Bx - 0x10000 or Bx

	return cstringformat("%d, %d", RegA, SignedBx), cstringformat("var%d = %d", RegA, SignedBx)
end

Handlers2.LOADK = function(Instruction)
	local RegA = Instruction.A
	local Bx = Instruction.Bx
	local Constant = Instruction.KTable[Bx + 1]

	return cstringformat("%d, %d", RegA, Bx), cstringformat("var%d = %s", RegA, KToStr(Constant))
end

Handlers2.LOADKX = function(Instruction)
	local RegA = Instruction.A
	local Aux = Instruction.Aux
	local Constant = Instruction.KTable[Aux + 1]

	return RegA, cstringformat("var%d = %s", RegA, KToStr(Constant))
end

Handlers2.MOVE = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B

	return cstringformat("%d, %d", RegA, RegB), cstringformat("var%d = var%d", RegA, RegB)
end

Handlers2.GETGLOBAL = function(Instruction)
	local RegA = Instruction.A
	local Compiler = Instruction.C
	local Aux = Instruction.Aux
	local NameK = Instruction.KTable[Aux + 1]
	local Name = NameK and NameK.Type == LbcConstantString and NameK.Value or "Invalid"

	return cstringformat("%d, %d [%d]", RegA, Compiler, Aux), cstringformat("var%d = %s", RegA, Name)
end

Handlers2.SETGLOBAL = function(Instruction)
	local RegA = Instruction.A
	local Compiler = Instruction.C
	local Aux = Instruction.Aux
	local NameK = Instruction.KTable[Aux + 1]
	local Name = NameK and NameK.Type == LbcConstantString and NameK.Value or "Invalid"

	return cstringformat("%d, %d [%d]", RegA, Compiler, Aux), cstringformat("%s = var%d", Name, RegA)
end

Handlers2.GETUPVAL = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B

	return cstringformat("%d, %d", RegA, RegB), cstringformat("var%d = up%d", RegA, RegB)
end

Handlers2.SETUPVAL = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B

	return cstringformat("%d, %d", RegA, RegB), cstringformat("up%d = var%d", RegB, RegA)
end

Handlers2.CLOSEUPVALS = function(Instruction)
	local RegA = Instruction.A

	return RegA, cstringformat("move_upvalues_to_heap(var%d->...)", RegA)
end

Handlers2.GETTABLE = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B
	local Compiler = Instruction.C

	return cstringformat("%d, %d, %d", RegA, RegB, Compiler),
		cstringformat("var%d = var%d[var%d]", RegA, RegB, Compiler)
end

Handlers2.SETTABLE = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B
	local Compiler = Instruction.C

	return cstringformat("%d, %d, %d", RegA, RegB, Compiler),
		cstringformat("var%d[var%d] = var%d", RegB, Compiler, RegA)
end

Handlers2.GETTABLEKS = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B
	local Compiler = Instruction.C
	local Aux = Instruction.Aux
	local Constant = Instruction.KTable[Aux + 1]
	local Name = KToStr(Constant)

	return cstringformat("%d, %d, %d [%d]", RegA, RegB, Compiler, Aux),
		cstringformat("var%d = var%d[%s]", RegA, RegB, Name)
end

Handlers2.SETTABLEKS = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B
	local Compiler = Instruction.C
	local Aux = Instruction.Aux
	local Constant = Instruction.KTable[Aux + 1] or "Invalid"
	local Name = KToStr(Constant)

	return cstringformat("%d, %d, %d [%d]", RegA, RegB, Compiler, Aux),
		cstringformat("var%d[%s] = var%d", RegB, Name, RegA)
end

Handlers2.GETTABLEN = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B
	local Compiler = Instruction.C

	return cstringformat("%d, %d, %d", RegA, RegB, Compiler),
		cstringformat("var%d = var%d[%d]", RegA, RegB, Compiler + 1)
end

Handlers2.SETTABLEN = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B
	local Compiler = Instruction.C

	return cstringformat("%d, %d, %d", RegA, RegB, Compiler),
		cstringformat("var%d[%d] = var%d", RegB, Compiler + 1, RegA)
end

Handlers2.NEWCLOSURE = function(Instruction)
	local RegA = Instruction.A
	local Bx = Instruction.Bx
	local ChildProto = Instruction.ChildProto
	local FuncName

	if
		ChildProto
		and ChildProto.Source
		and ChildProto.Source ~= InvSrc
		and #ChildProto.Source > 0
		and #ChildProto.Source < 500
	then
		FuncName = ChildProto.Source
	else
		local ProtoIndex = (ChildProto and ChildProto.ProtoIndex) or Bx
		FuncName = AnonFn .. ProtoIndex
	end

	return cstringformat("%d, %d", RegA, Bx), cstringformat("var%d = %s", RegA, FuncName)
end

Handlers2.NAMECALL = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B
	local Compiler = Instruction.C
	local Aux = Instruction.Aux
	local Constant = Instruction.KTable[Aux + 1]
	local MethodName = KToStr(Constant)
	local Comment =
		cstringformat("var%d = var%d; var%d = var%d.%s -- Invokes __namecall", RegA + 1, RegB, RegA, RegB, MethodName)

	return cstringformat("%d, %d, %d [%d]", RegA, RegB, Compiler, Aux), Comment
end

Handlers2.GETUDATAKS = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B
	local Compiler = Instruction.C
	local Aux = cbit32band(Instruction.Aux or 0, 0xFFFF)
	local Constant = Instruction.KTable[Aux + 1]
	local Name = KToStr(Constant)
	return cstringformat("%d, %d, %d [%d]", RegA, RegB, Compiler, Aux),
		cstringformat("var%d = var%d[%s]", RegA, RegB, Name)
end

Handlers2.SETUDATAKS = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B
	local Compiler = Instruction.C
	local Aux = cbit32band(Instruction.Aux or 0, 0xFFFF)
	local Constant = Instruction.KTable[Aux + 1] or "Invalid"
	local Name = KToStr(Constant)
	return cstringformat("%d, %d, %d [%d]", RegA, RegB, Compiler, Aux),
		cstringformat("var%d[%s] = var%d", RegB, Name, RegA)
end

Handlers2.NAMECALLUDATA = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B
	local Compiler = Instruction.C
	local Aux = cbit32band(Instruction.Aux or 0, 0xFFFF)
	local Constant = Instruction.KTable[Aux + 1]
	local MethodName = KToStr(Constant)
	local Comment =
		cstringformat("var%d = var%d; var%d = var%d.%s -- Invokes __namecall", RegA + 1, RegB, RegA, RegB, MethodName)
	return cstringformat("%d, %d, %d [%d]", RegA, RegB, Compiler, Aux), Comment
end

Handlers2.NEWCLASSMEMBER = function(Instruction)
	local RegA, RegB, Compiler = Instruction.A, Instruction.B, Instruction.C
	local Aux = Instruction.Aux or 0
	local Operands = cstringformat("%d, %d, %d [%d]", RegA, RegB, Compiler, Aux)
	if cbit32band(RegB, 1) == 1 then
		return Operands,
			cstringformat("var%d._pmethod%d = var%d -- private class method", RegA, cbit32band(Aux, 0xFF), Compiler)
	end
	return Operands,
		cstringformat("var%d[%s] = var%d -- public class member", RegA, KToStr(Instruction.KTable[Aux + 1]), Compiler)
end

Handlers2.CALLFB = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B
	local Compiler = Instruction.C
	return cstringformat("%d, %d, %d", RegA, RegB, Compiler), cstringformat("var%d(...) -- CALL with feedback", RegA)
end

Handlers2.CMPPROTO = function(Instruction)
	local RegA = Instruction.A
	local SBx = Instruction.SBx
	local CodeIndex = Instruction.CodeIndex
	return cstringformat("%d, %d", RegA, SBx),
		cstringformat("if var%d ~= prototype then goto [%d] end", RegA, CodeIndex + 1 + SBx)
end

Handlers2.FASTPCALL = function(Instruction)
	local RegA = Instruction.A
	local Compiler = Instruction.C
	local CodeIndex = Instruction.CodeIndex
	return cstringformat("%d, %d", RegA, Compiler),
		cstringformat("-- fast protected call; fallback at [%d]", CodeIndex + 1 + Compiler)
end

Handlers2.NEWCLASS = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B
	local Compiler = Instruction.C
	local Aux = Instruction.Aux or 0
	local Constant = Instruction.KTable[Aux + 1]
	return cstringformat("%d, %d, %d [%d]", RegA, RegB, Compiler, Aux),
		cstringformat("var%d = class(%s)", RegA, KToStr(Constant))
end

Handlers2.CONSTRUCT = function(Instruction)
	local RegA, RegB, Compiler = Instruction.A, Instruction.B, Instruction.C
	local Aux = Instruction.Aux or 0
	return cstringformat("%d, %d, %d [%d]", RegA, RegB, Compiler, Aux),
		cstringformat(
			"var%d = {...} -- template from feedback slot %d; builds an instance if var%d is a class",
			RegA,
			Aux,
			RegB
		)
end

Handlers2.FINCONSTRUCT = function(Instruction)
	local RegA, Compiler = Instruction.A, Instruction.C
	local CodeIndex = Instruction.CodeIndex
	return cstringformat("%d, %d", RegA, Compiler),
		cstringformat(
			"if var%d is an object then (finish the CALL at [%d] and goto [%d]) end",
			RegA,
			CodeIndex + 1 + Compiler,
			CodeIndex + 2 + Compiler
		)
end

Handlers2.GETPRIVATEFIELD = function(Instruction)
	local RegA, RegB, Compiler = Instruction.A, Instruction.B, Instruction.C
	local Aux = Instruction.Aux or 0
	local Index = cbit32band(Aux, 0xFF)
	local IsStatic = cbit32band(cbit32rshift(Aux, 8), 1) == 1
	local IsNamecall = cbit32band(cbit32rshift(Aux, 9), 1) == 1
	local Name = (IsStatic and "_pmethod" or "_pfield") .. Index
	local Comment = cstringformat(
		"var%d = var%d.%s -- private %s (class checked via upvalue %d)",
		RegA,
		RegB,
		Name,
		IsStatic and "static member" or "field",
		Compiler
	)
	if IsNamecall then
		Comment = Comment .. cstringformat("; var%d = var%d", RegA + 1, RegB)
	end
	return cstringformat("%d, %d, %d [%d]", RegA, RegB, Compiler, Aux), Comment
end

Handlers2.SETPRIVATEFIELD = function(Instruction)
	local RegA, RegB, Compiler = Instruction.A, Instruction.B, Instruction.C
	local Aux = Instruction.Aux or 0
	return cstringformat("%d, %d, %d [%d]", RegA, RegB, Compiler, Aux),
		cstringformat(
			"var%d._pfield%d = var%d -- private field (class checked via upvalue %d)",
			RegB,
			cbit32band(Aux, 0xFF),
			RegA,
			Compiler
		)
end

Handlers2.CALL = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B
	local Compiler = Instruction.C
	local ArgCount = RegB - 1
	local RetCount = Compiler - 1
	local Args

	if RegB == 0 then
		Args = "var" .. (RegA + 1) .. "->(top)"
	elseif ArgCount == 0 then
		Args = ""
	elseif ArgCount == 1 then
		Args = "var" .. (RegA + 1)
	elseif ArgCount == 2 then
		Args = "var" .. (RegA + 1) .. ", var" .. (RegA + 2)
	elseif ArgCount == 3 then
		Args = "var" .. (RegA + 1) .. ", var" .. (RegA + 2) .. ", var" .. (RegA + 3)
	else
		local ArgList = ctablecreate(ArgCount)
		for J = 1, ArgCount do
			ArgList[J] = "var" .. (RegA + J)
		end
		Args = ctableconcat(ArgList, ", ")
	end

	local Rets
	if Compiler == 0 then
		Rets = "var" .. RegA .. "->(top)"
	elseif RetCount == 0 then
		Rets = ""
	elseif RetCount == 1 then
		Rets = "var" .. RegA
	elseif RetCount == 2 then
		Rets = "var" .. RegA .. ", var" .. (RegA + 1)
	elseif RetCount == 3 then
		Rets = "var" .. RegA .. ", var" .. (RegA + 1) .. ", var" .. (RegA + 2)
	else
		local RetList = ctablecreate(RetCount)
		for J = 0, RetCount - 1 do
			RetList[J + 1] = "var" .. (RegA + J)
		end
		Rets = ctableconcat(RetList, ", ")
	end

	local CallStr = cstringformat("var%d(%s)", RegA, Args)
	if Rets ~= "" then
		CallStr = Rets .. " = " .. CallStr
	end
	return cstringformat("%d, %d, %d", RegA, RegB, Compiler), CallStr
end

Handlers2.RETURN = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B
	local RetStr
	if RegB == 0 then
		RetStr = "return var" .. RegA .. "->(top)"
	elseif RegB == 1 then
		RetStr = "return"
	elseif RegB == 2 then
		RetStr = "return var" .. RegA
	elseif RegB == 3 then
		RetStr = "return var" .. RegA .. ", var" .. (RegA + 1)
	else
		local Rets = ctablecreate(RegB - 1)
		for J = 0, RegB - 2 do
			Rets[J + 1] = "var" .. (RegA + J)
		end
		RetStr = "return " .. ctableconcat(Rets, ", ")
	end
	return cstringformat("%d, %d", RegA, RegB), RetStr
end

Handlers2.JUMP = function(Instruction)
	local SBx = Instruction.SBx
	local CodeIndex = Instruction.CodeIndex

	return SBx, cstringformat("-- goto [%d]", CodeIndex + 1 + SBx)
end

Handlers2.JUMPBACK = function(Instruction)
	local SBx = Instruction.SBx
	local CodeIndex = Instruction.CodeIndex

	return SBx, cstringformat("-- goto [%d] (likely while/repeat loop)", CodeIndex + 1 + SBx)
end

Handlers2.JUMPX = function(Instruction)
	local SAx = Instruction.SAx
	local CodeIndex = Instruction.CodeIndex

	return SAx, cstringformat("-- goto [%d]", CodeIndex + 1 + SAx)
end

Handlers2.FORNPREP = function(Instruction)
	local RegA = Instruction.A
	local Bx = Instruction.Bx
	local CodeIndex = Instruction.CodeIndex
	local Comment = cstringformat(
		"for var%d = var%d, var%d, var%d do -- If loop shouldn't start (var%d > var%d) then goto [%d]",
		RegA + 3,
		RegA + 2,
		RegA,
		RegA + 1,
		RegA + 2,
		RegA,
		CodeIndex + 1 + Bx
	)

	return cstringformat("%d, %d", RegA, Bx), Comment
end

Handlers2.FORNLOOP = function(Instruction)
	local RegA = Instruction.A
	local SBx = Instruction.SBx
	local CodeIndex = Instruction.CodeIndex
	local Comment = cstringformat(
		"var%d += var%d; if var%d <= var%d then goto [%d] end",
		RegA + 2,
		RegA + 1,
		RegA + 2,
		RegA,
		CodeIndex + 1 + SBx
	)

	return cstringformat("%d, %d", RegA, SBx), Comment
end

Handlers2.FORGPREP = function(Instruction)
	local RegA = Instruction.A
	local SBx = Instruction.SBx
	local CodeIndex = Instruction.CodeIndex
	local Comment = cstringformat(
		"for var%d->... in var%d, var%d, var%d do -- If loop shouldn't start then goto [%d]",
		RegA + 3,
		RegA,
		RegA + 1,
		RegA + 2,
		CodeIndex + 1 + SBx
	)

	return cstringformat("%d, %d", RegA, SBx), Comment
end

Handlers2.FORGPREP_INEXT = Handlers2.FORGPREP
Handlers2.FORGPREP_NEXT = Handlers2.FORGPREP

Handlers2.FORGLOOP = function(Instruction)
	local RegA = Instruction.A
	local SBx = Instruction.SBx
	local Aux = Instruction.Aux or 0
	local CodeIndex = Instruction.CodeIndex
	local Compiler = cbit32band(Aux, 0xFF)
	local ReturnVarsStr
	if Compiler == 0 then
		ReturnVarsStr = ""
	elseif Compiler == 1 then
		ReturnVarsStr = "var" .. (RegA + 3)
	elseif Compiler == 2 then
		ReturnVarsStr = "var" .. (RegA + 3) .. ", var" .. (RegA + 4)
	else
		local Rets = ctablecreate(Compiler)
		for J = 0, Compiler - 1 do
			Rets[J + 1] = "var" .. (RegA + 3 + J)
		end
		ReturnVarsStr = ctableconcat(Rets, ", ")
	end
	return cstringformat("%d, %d [0x%08X]", RegA, SBx, Aux),
		cstringformat(
			"%s = var%d(var%d, var%d); if var%d ~= nil then goto [%d] end",
			ReturnVarsStr,
			RegA,
			RegA + 1,
			RegA + 2,
			RegA + 3,
			CodeIndex + 1 + SBx
		)
end

Handlers2.MINUS = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B

	return cstringformat("%d, %d", RegA, RegB), cstringformat("var%d = -var%d", RegA, RegB)
end

Handlers2.LENGTH = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B

	return cstringformat("%d, %d", RegA, RegB), cstringformat("var%d = #var%d", RegA, RegB)
end

Handlers2.NEWTABLE = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B
	local Aux = Instruction.Aux or 0
	local Comment

	if Aux == 0 then
		Comment = "{}"
	else
		Comment = "table.create(" .. Aux .. ")"
	end

	return cstringformat("%d, %d [%d]", RegA, RegB, Aux), cstringformat("var%d = %s", RegA, Comment)
end

Handlers2.DUPTABLE = function(Instruction)
	local RegA = Instruction.A
	local Bx = Instruction.Bx

	return cstringformat("%d, %d", RegA, Bx), cstringformat("var%d = {} -- from template %d", RegA, Bx)
end

Handlers2.SETLIST = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B
	local Compiler = Instruction.C
	local Aux = Instruction.Aux
	local Count = Compiler - 1
	local StartIndex = Aux
	local EndIndex = StartIndex + Count - 1
	local SourceVars = {}

	for J = 1, Count do
		SourceVars[#SourceVars + 1] = "var" .. (RegB + J - 1)
	end

	local Comment = cstringformat("var%d[%d->%d] = %s", RegA, StartIndex, EndIndex, ctableconcat(SourceVars, "->"))

	return cstringformat("%d, %d, %d [%d]", RegA, RegB, Compiler, Aux), Comment
end

Handlers2.CONCAT = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B
	local Compiler = Instruction.C

	return cstringformat("%d, %d, %d", RegA, RegB, Compiler),
		cstringformat("var%d = var%d .. var%d", RegA, RegB, Compiler)
end

Handlers2.NOT = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B

	return cstringformat("%d, %d", RegA, RegB), cstringformat("var%d = not var%d", RegA, RegB)
end

Handlers2.DUPCLOSURE = function(Instruction)
	local RegA = Instruction.A
	local Bx = Instruction.Bx
	local Constant = Instruction.KTable[Bx + 1]
	local ProtoIndex = Constant.Value
	local TargetProtoData

	if Instruction.AllProtos then
		TargetProtoData = Instruction.AllProtos[ProtoIndex + 1]
	end

	local FuncName

	if
		TargetProtoData
		and TargetProtoData.RawProto.Source
		and TargetProtoData.RawProto.Source ~= InvSrc
		and #TargetProtoData.RawProto.Source < 500
	then
		FuncName = TargetProtoData.RawProto.Source
	else
		FuncName = AnonFn .. ProtoIndex
	end

	return cstringformat("%d, %d", RegA, Bx), cstringformat("var%d = %s", RegA, FuncName)
end

Handlers2.GETIMPORT = function(Instruction)
	local RegA = Instruction.A
	local Bx = Instruction.Bx
	local Aux = Instruction.Aux or 0
	local Kt = Instruction.KTable
	local ImportKonstant = Kt[Bx + 1]

	if not ImportKonstant or ImportKonstant.Type ~= 4 then
		return cstringformat("%d, %d", RegA, Bx),
			cstringformat("var%d = --[[ Invalid Import Constant at K%d ]]", RegA, Bx)
	end

	local ImportId = ImportKonstant.Value
	local Count = cbit32rshift(ImportId, 30)
	local ImportedPath

	if Count == 1 then
		local K1 = Kt[cbit32band(cbit32rshift(ImportId, 20), 1023) + 1]
		ImportedPath = (K1 and K1.Type == 3 and K1.Value) or InvPart
	elseif Count == 2 then
		local K1 = Kt[cbit32band(cbit32rshift(ImportId, 20), 1023) + 1]
		local K2 = Kt[cbit32band(cbit32rshift(ImportId, 10), 1023) + 1]
		local P1 = (K1 and K1.Type == 3 and K1.Value) or InvPart
		local P2 = (K2 and K2.Type == 3 and K2.Value) or InvPart
		ImportedPath = P1 .. "." .. P2
	elseif Count == 3 then
		local K1 = Kt[cbit32band(cbit32rshift(ImportId, 20), 1023) + 1]
		local K2 = Kt[cbit32band(cbit32rshift(ImportId, 10), 1023) + 1]
		local K3 = Kt[cbit32band(ImportId, 1023) + 1]
		local P1 = (K1 and K1.Type == 3 and K1.Value) or InvPart
		local P2 = (K2 and K2.Type == 3 and K2.Value) or InvPart
		local P3 = (K3 and K3.Type == 3 and K3.Value) or InvPart
		ImportedPath = P1 .. "." .. P2 .. "." .. P3
	else
		ImportedPath = "unknown_import"
	end

	return cstringformat("%d, %d [0x%X]", RegA, Bx, Aux), cstringformat("var%d = %s", RegA, ImportedPath)
end

local CaptureTypes = { [0] = "Readable", [1] = "Readable and writable", [2] = "Upvalue" }

Handlers2.CAPTURE = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B
	local UpvalIndex = Instruction.UpvalIndex
	return cstringformat("%d, %d", RegA, RegB),
		cstringformat("up%d = var%d -- %s", UpvalIndex, RegB, CaptureTypes[RegA] or "UNKNOWN")
end

local function MakeJumpHandler(Op, Sym, NotOp)
	return function(Instruction)
		local RegA = Instruction.A
		local Compiler = Instruction.C
		local AuxIsK = Instruction.AuxIsK
		local Proto = Instruction.Proto
		local CodeIndex = Instruction.CodeIndex
		local SBx = Instruction.SBx
		local KStr = AuxIsK and KToStr(Proto.KTable[Compiler + 1]) or ("var" .. Compiler)
		local Condition = cstringformat("var%d %s %s", RegA, Sym, KStr)

		if NotOp then
			Condition = "not (" .. Condition .. ")"
		end

		local Comment = cstringformat("if %s then goto [%d] end", Condition, CodeIndex + 1 + SBx)

		return cstringformat("%d, %d [%d]", RegA, Compiler, Instruction.Aux), Comment
	end
end

local JumpOps = { EQ = "==", LE = "<=", LT = "<" }

for Op, Sym in cpairs(JumpOps) do
	Handlers2["JUMPIF" .. Op] = MakeJumpHandler(Op, Sym, false)
	Handlers2["JUMPIFNOT" .. Op] = MakeJumpHandler(Op, Sym, true)
end

Handlers2["JUMPIFEQ"] = function(Instruction)
	local RegA = Instruction.A
	local Compiler = Instruction.C
	local Aux = Instruction.Aux
	local CodeIndex = Instruction.CodeIndex
	local SBx = Instruction.SBx

	return cstringformat("%d, %d [%d]", RegA, Compiler, Aux),
		cstringformat("if var%d == var%d then goto [%d] end", RegA, Compiler, CodeIndex + 1 + SBx)
end

Handlers2["JUMPIFNOTEQ"] = function(Instruction)
	local RegA = Instruction.A
	local Compiler = Instruction.C
	local Aux = Instruction.Aux
	local CodeIndex = Instruction.CodeIndex
	local SBx = Instruction.SBx

	return cstringformat("%d, %d [%d]", RegA, Compiler, Aux),
		cstringformat("if var%d ~= var%d then goto [%d] end", RegA, Compiler, CodeIndex + 1 + SBx)
end

Handlers2["JUMPIF"] = function(Instruction)
	local RegA = Instruction.A
	local SBx = Instruction.SBx
	local CodeIndex = Instruction.CodeIndex

	return cstringformat("%d, %d", RegA, SBx), cstringformat("if var%d then goto [%d] end", RegA, CodeIndex + 1 + SBx)
end

Handlers2["JUMPIFNOT"] = function(Instruction)
	local RegA = Instruction.A
	local SBx = Instruction.SBx
	local CodeIndex = Instruction.CodeIndex

	return cstringformat("%d, %d", RegA, SBx),
		cstringformat("if not var%d then goto [%d] end", RegA, CodeIndex + 1 + SBx)
end

local function MakeJUMPXEQKHandler(ConstType)
	return function(Instruction)
		local RegA = Instruction.A
		local Compiler = Instruction.C
		local Aux = Instruction.Aux
		local SBx = Instruction.SBx
		local CodeIndex = Instruction.CodeIndex
		local IsNot = cbit32band(Aux, 0x80000000) ~= 0
		local OpSym = IsNot and "~=" or "=="
		local ConstData = cbit32band(Aux, 0x7FFFFFFF)
		local TargetPc = CodeIndex + 1 + SBx
		local ConstStr = "???"

		if ConstType == "NIL" then
			ConstStr = "nil"
		elseif ConstType == "B" then
			ConstStr = (ConstData == 1) and "true" or "false"
		elseif ConstType == "N" or ConstType == "S" then
			local Constant = Instruction.KTable[ConstData + 1]
			ConstStr = KToStr(Constant)
		end

		local OperandsStr = cstringformat("%d, %d [0x%08X]", RegA, Compiler, Aux)
		local CommentStr = cstringformat("if var%d %s %s then goto [%d] end", RegA, OpSym, ConstStr, TargetPc)

		return OperandsStr, CommentStr
	end
end

Handlers2["JUMPXEQKNIL"] = MakeJUMPXEQKHandler("NIL")
Handlers2["JUMPXEQKB"] = MakeJUMPXEQKHandler("B")
Handlers2["JUMPXEQKN"] = MakeJUMPXEQKHandler("N")
Handlers2["JUMPXEQKS"] = MakeJUMPXEQKHandler("S")
local MathOps = { ADD = "+", SUB = "-", MUL = "*", DIV = "/", IDIV = "//", MOD = "%", POW = "^" }

for Op, Sym in cpairs(MathOps) do
	Handlers2[Op] = function(Instruction)
		local RegA = Instruction.A
		local RegB = Instruction.B
		local Compiler = Instruction.C

		return cstringformat("%d, %d, %d", RegA, RegB, Compiler),
			cstringformat("var%d = var%d %s var%d", RegA, RegB, Sym, Compiler)
	end

	Handlers2[Op .. "K"] = function(Instruction)
		local RegA = Instruction.A
		local RegB = Instruction.B
		local Compiler = Instruction.C
		local Constant = Instruction.KTable[Compiler + 1]

		return cstringformat("%d, %d, %d", RegA, RegB, Compiler),
			cstringformat("var%d = var%d %s %s", RegA, RegB, Sym, KToStr(Constant))
	end
end

Handlers2["SUBRK"] = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B
	local Compiler = Instruction.C
	local Constant = Instruction.KTable[RegB + 1]

	return cstringformat("%d, %d, %d", RegA, RegB, Compiler),
		cstringformat("var%d = %s - var%d", RegA, KToStr(Constant), Compiler)
end

Handlers2["DIVRK"] = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B
	local Compiler = Instruction.C
	local Constant = Instruction.KTable[RegB + 1]

	return cstringformat("%d, %d, %d", RegA, RegB, Compiler),
		cstringformat("var%d = %s / var%d", RegA, KToStr(Constant), Compiler)
end

local AndOrOps = { "AND", "OR" }

for Index = 1, #AndOrOps do
	local Op = AndOrOps[Index]
	local Sym = cstringlower(Op)

	Handlers2[Op] = function(Instruction)
		local RegA = Instruction.A
		local RegB = Instruction.B
		local Compiler = Instruction.C

		return cstringformat("%d, %d, %d", RegA, RegB, Compiler),
			cstringformat("var%d = var%d %s var%d", RegA, RegB, Sym, Compiler)
	end

	Handlers2[Op .. "K"] = function(Instruction)
		local RegA = Instruction.A
		local RegB = Instruction.B
		local Compiler = Instruction.C
		local Constant = Instruction.KTable[Compiler + 1]

		return cstringformat("%d, %d, %d", RegA, RegB, Compiler),
			cstringformat("var%d = var%d %s %s", RegA, RegB, Sym, KToStr(Constant))
	end
end

local function GetBuiltinName(Id)
	return BuiltInFunctionsMap[Id] or "unknown_function"
end

Handlers2.FASTCALL = function(Instruction)
	local RegA = Instruction.A
	local Compiler = Instruction.C
	local FuncName = GetBuiltinName(RegA)

	return cstringformat("%d, %d", RegA, Compiler), cstringformat("... = %s(...)", FuncName)
end

Handlers2.FASTCALL1 = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B
	local Compiler = Instruction.C
	local FuncName = GetBuiltinName(RegA)

	return cstringformat("%d, %d, %d", RegA, RegB, Compiler), cstringformat("... = %s(var%d)", FuncName, RegB)
end

Handlers2.FASTCALL2 = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B
	local Compiler = Instruction.C
	local Aux = Instruction.Aux
	local FuncName = GetBuiltinName(RegA)
	local Arg2 = cbit32band(Aux, 0xFF)

	return cstringformat("%d, %d, %d [0x%X]", RegA, RegB, Compiler, Aux),
		cstringformat("... = %s(var%d, var%d)", FuncName, RegB, Arg2)
end

Handlers2.FASTCALL2K = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B
	local Compiler = Instruction.C
	local Aux = Instruction.Aux
	local Proto = Instruction.Proto
	local FuncName = GetBuiltinName(RegA)
	local Constant = Proto.KTable[Aux + 1]

	return cstringformat("%d, %d, %d [0x%X]", RegA, RegB, Compiler, Aux),
		cstringformat("... = %s(var%d, %s)", FuncName, RegB, KToStr(Constant))
end

Handlers2.FASTCALL3 = function(Instruction)
	local RegA = Instruction.A
	local RegB = Instruction.B
	local Compiler = Instruction.C
	local Aux = Instruction.Aux
	local FuncName = GetBuiltinName(RegA)
	local Arg2 = cbit32band(Aux, 0xFF)
	local Arg3 = cbit32band(cbit32rshift(Aux, 8), 0xFF)

	return cstringformat("%d, %d, %d [0x%X]", RegA, RegB, Compiler, Aux),
		cstringformat("... = %s(var%d, var%d, var%d)", FuncName, RegB, Arg2, Arg3)
end

OpcodeHandlerMaps[5] = Handlers2
OpcodeHandlerMaps[6] = Handlers2
OpcodeHandlerMaps[7] = Handlers2
OpcodeHandlerMaps[8] = Handlers2
OpcodeHandlerMaps[9] = Handlers2
OpcodeHandlerMaps[10] = Handlers2
OpcodeHandlerMaps[11] = Handlers2
OpcodeHandlerMaps[12] = Handlers2
OpcodeHandlerMaps[13] = Handlers2
OpcodeHandlerMaps[14] = Handlers2
OpcodeHandlerMaps[100] = Handlers2
OpcodeHandlerMaps[3] = Handlers2
OpcodeHandlerMaps[4] = Handlers2

for HandlerName in cpairs(Handlers2) do
	BytecodeUpdateStatus.HandWritten[HandlerName] = true
end

local function MakeGenericHandler(Name, Doc)
	local Fields = Doc.Fields or {}
	local Desc = Doc.Desc or ""
	local Order = { "A", "B", "C", "D", "E", "AUX" }
	return function(I)
		local Operands, Notes = {}, {}
		for _, Letter in cipairs(Order) do
			local Data = Fields[Letter]
			if Data ~= nil and (Letter ~= "AUX" or I.Aux ~= nil) then
				local Value
				if Letter == "A" then
					Value = I.A
				elseif Letter == "B" then
					Value = I.B
				elseif Letter == "C" then
					Value = I.C
				elseif Letter == "D" then
					Value = I.SBx
				elseif Letter == "E" then
					local Expr = I.SAx or 0
					Value = Expr >= 0x800000 and Expr - 0x1000000 or Expr
				else
					Value = I.Aux
				end
				local IsNum = ctype(Value) == "number"
				Operands[#Operands + 1] = (Letter == "AUX" and IsNum) and cstringformat("[0x%X]", Value)
					or ctostring(Value)
				local Low = Data:lower()
				if IsNum and Low:find("jump offset", 1, true) then
					Notes[#Notes + 1] = cstringformat("goto [%d]", (I.CodeIndex or 0) + 1 + Value)
				elseif IsNum and Low:find("constant table index", 1, true) then
					local Constant = I.KTable and I.KTable[Value + 1]
					Notes[#Notes + 1] = Constant and cstringformat("%s = %s", Letter, KToStr(Constant))
						or cstringformat("%s = K[%d]", Letter, Value)
				elseif IsNum and Low:find("register", 1, true) then
					Notes[#Notes + 1] = cstringformat("%s = var%d", Letter, Value)
				else
					Notes[#Notes + 1] = cstringformat("%s = %s", Letter, ctostring(Value))
				end
			end
		end
		local Comment = "[auto] "
			.. (Desc ~= "" and (Desc .. " ") or (Name .. " "))
			.. "("
			.. ctableconcat(Notes, "; ")
			.. ")"
		return ctableconcat(Operands, ", "), Comment
	end
end

for _, Name in cipairs(BytecodeUpdateStatus.AddedOpcodes) do
	local Doc = BytecodeUpdateStatus.Docs[Name]
	if Handlers2[Name] == nil and Doc then
		Handlers2[Name] = MakeGenericHandler(Name, Doc)
	end
end

for Value in cpairs(OpInfoMaps) do
	if OpcodeHandlerMaps[Value] == nil then
		OpcodeHandlerMaps[Value] = Handlers2
	end
end

return {
	OpcodeHandlerMaps = OpcodeHandlerMaps,
}
end)()

modules["Disassembler"] = (function()
local BytecodeUpdater = modules["BytecodeUpdater"]

local BytecodeUpdateStatus = BytecodeUpdater.BytecodeUpdateStatus

local Disassembler = {}
Disassembler.BytecodeUpdate = BytecodeUpdateStatus
return Disassembler
end)()

modules["OpIds"] = (function()
local Opid, OpUnsup = {}, 0

local Names = {
	"MOVE",
	"LOADK",
	"CALL",
	"CALLFB",
	"LOADN",
	"GETIMPORT",
	"GETTABLEKS",
	"GETUDATAKS",
	"GETUPVAL",
	"LOADB",
	"SETTABLEKS",
	"SETUDATAKS",
	"GETGLOBAL",
	"SETGLOBAL",
	"RETURN",
	"CAPTURE",
	"SETTABLE",
	"GETTABLE",
	"NAMECALL",
	"NAMECALLUDATA",
	"GETTABLEN",
	"SETTABLEN",
	"SETUPVAL",
	"NEWTABLE",
	"DUPTABLE",
	"NEWCLOSURE",
	"DUPCLOSURE",
	"LOADNIL",
	"LOADKX",
	"CLOSEUPVALS",
	"GETVARARGS",
	"SETLIST",
	"CONCAT",
	"NOT",
	"MINUS",
	"LENGTH",
	"AND",
	"OR",
	"ANDK",
	"ORK",
	"ADD",
	"SUB",
	"MUL",
	"DIV",
	"MOD",
	"POW",
	"IDIV",
	"ADDK",
	"SUBK",
	"MULK",
	"DIVK",
	"MODK",
	"POWK",
	"IDIVK",
	"SUBRK",
	"DIVRK",
	"JUMP",
	"JUMPBACK",
	"JUMPX",
	"JUMPIF",
	"JUMPIFNOT",
	"JUMPIFEQ",
	"JUMPIFNOTEQ",
	"JUMPIFLE",
	"JUMPIFNOTLE",
	"JUMPIFLT",
	"JUMPIFNOTLT",
	"JUMPXEQKNIL",
	"JUMPXEQKB",
	"JUMPXEQKN",
	"JUMPXEQKS",
	"FORNPREP",
	"FORNLOOP",
	"FORGPREP",
	"FORGPREP_NEXT",
	"FORGPREP_INEXT",
	"FORGLOOP",
	"FASTCALL",
	"FASTCALL1",
	"FASTCALL2",
	"FASTCALL2K",
	"FASTCALL3",
	"FASTPCALL",
	"NOP",
	"BREAK",
	"COVERAGE",
	"PREPVARARGS",
	"CMPPROTO",
	"NATIVECALL",
	"NEWCLASS",
	"NEWCLASSMEMBER",
	"CONSTRUCT",
	"FINCONSTRUCT",
	"GETPRIVATEFIELD",
	"SETPRIVATEFIELD",
}

for Id = 1, #Names do
	Opid[Names[Id]] = Id
end

OpUnsup = #Names + 1

return {
	OpUnsup = OpUnsup,
	Opid = Opid,
}
end)()

modules["Deserializer"] = (function()
local Constants = modules["Constants"]
local Disassembler = modules["Disassembler"]
local OpIds = modules["OpIds"]
local OpcodeMaps = modules["OpcodeMaps"]
local Opcodes = modules["Opcodes"]

local LbcConstantBoolean = Constants.LbcConstantBoolean
local LbcConstantClassShape = Constants.LbcConstantClassShape
local LbcConstantClosure = Constants.LbcConstantClosure
local LbcConstantImport = Constants.LbcConstantImport
local LbcConstantInteger = Constants.LbcConstantInteger
local LbcConstantNumber = Constants.LbcConstantNumber
local LbcConstantString = Constants.LbcConstantString
local LbcConstantTable = Constants.LbcConstantTable
local LbcConstantTableWithConstants = Constants.LbcConstantTableWithConstants
local LbcConstantVector = Constants.LbcConstantVector
local LbcConstantVectorDouble = Constants.LbcConstantVectorDouble
local LbcVersionClasses = Constants.LbcVersionClasses
local LbcVersionMin = Constants.LbcVersionMin
local OpUnsup = OpIds.OpUnsup
local Opid = OpIds.Opid
local InvSrc = OpcodeMaps.InvSrc
local OpInfoMaps = Opcodes.OpInfoMaps

local ReadProto
local Deserialize

local function CreateEmptyProto()
	return {
		CodeTable = {},
		KTable = {},
		PTable = {},
		SmallLineInfo = {},
		LargeLineInfo = {},
		LineInfoCompKey = 0,
		Locals = {},
		UpvalNames = {},
	}
end

local Buf, Offset, CurrentBufferLen

local function NextByte()
	if Offset >= CurrentBufferLen then
		error("Attempted to read 1 byte at position " .. Offset .. ", buffer length " .. CurrentBufferLen)
	end
	local Value = cbufferreadu8(Buf, Offset)
	Offset = Offset + 1
	return Value
end

local function NextUint32()
	if Offset + 3 >= CurrentBufferLen then
		error("Attempted to read 4 bytes at position " .. Offset)
	end
	local Value = cbufferreadu32(Buf, Offset)
	Offset = Offset + 4
	return Value
end

local function NextInt()
	if Offset + 3 >= CurrentBufferLen then
		error("Attempted to read 4 bytes (int32) at position " .. Offset)
	end
	local Value = cbufferreadi32(Buf, Offset)
	Offset = Offset + 4
	return Value
end

local function NextFloat()
	if Offset + 3 >= CurrentBufferLen then
		error("Attempted to read 4 bytes (float32) at position " .. Offset)
	end
	local Value = cbufferreadf32(Buf, Offset)
	Offset = Offset + 4
	return Value
end

local function NextDouble()
	if Offset + 7 >= CurrentBufferLen then
		error("Attempted to read 8 bytes (float64) at position " .. Offset)
	end
	local Value = cbufferreadf64(Buf, Offset)
	Offset = Offset + 8
	return Value
end

local function NextVarInt()
	local Result = 0
	local Shift = 0
	while true do
		if Offset >= CurrentBufferLen then
			error("Truncated varint at " .. Offset)
		end
		local RegB = cbufferreadu8(Buf, Offset)
		Offset = Offset + 1
		Result = cbit32bor(Result, cbit32lshift(cbit32band(RegB, 0x7F), Shift))
		if cbit32band(RegB, 0x80) == 0 then
			break
		end
		Shift = Shift + 7
	end
	return Result
end

local function NextVarInt64()
	local Result = 0
	local Mult = 1
	while true do
		if Offset >= CurrentBufferLen then
			error("Truncated varint64 at " .. Offset)
		end
		local RegB = cbufferreadu8(Buf, Offset)
		Offset = Offset + 1
		Result = Result + cbit32band(RegB, 0x7F) * Mult
		if cbit32band(RegB, 0x80) == 0 then
			break
		end
		Mult = Mult * 128
	end
	return Result
end

local function NextString()
	local Length = NextVarInt()
	if Length == 0 then
		return ""
	end
	if Offset + Length > CurrentBufferLen then
		error(("Attempted to read string of length %d at position %d"):format(Length, Offset))
	end
	local Result = cbufferreadstring(Buf, Offset, Length)
	Offset = Offset + Length
	return Result
end

function Disassembler.ReadConstant(StringTable)
	local Type = NextByte()

	if Type == LbcConstantString then
		local Index = NextVarInt()
		return { Type = Type, Value = StringTable[Index] or "Invalid string index" }
	elseif Type == LbcConstantNumber then
		return { Type = Type, Value = NextDouble() }
	elseif Type == LbcConstantImport then
		return { Type = Type, Value = NextUint32() }
	elseif Type == LbcConstantBoolean then
		return { Type = Type, Value = NextByte() == 1 }
	elseif Type == LbcConstantTable then
		local SizeKey = NextVarInt()
		local Keys = ctablecreate(SizeKey)

		for I = 1, SizeKey do
			Keys[I] = NextVarInt() + 1
		end

		return { Type = Type, Value = { Size = SizeKey, Ids = Keys } }
	elseif Type == LbcConstantClosure then
		return { Type = Type, Value = NextVarInt() }
	elseif Type == LbcConstantVector then
		local Vec = ctablecreate(4)

		for I = 1, 4 do
			Vec[I] = NextFloat()
		end

		return { Type = Type, Value = Vec }
	elseif Type == LbcConstantVectorDouble then
		local Vec = ctablecreate(4)

		for I = 1, 4 do
			Vec[I] = NextDouble()
		end

		return { Type = Type, Value = Vec }
	elseif Type == LbcConstantTableWithConstants then
		local SizeKey = NextVarInt()
		local Keys = ctablecreate(SizeKey)
		local ConstantIndices = ctablecreate(SizeKey)

		for I = 1, SizeKey do
			Keys[I] = NextVarInt() + 1
			ConstantIndices[I] = NextInt()
		end

		return { Type = Type, Value = { Size = SizeKey, Ids = Keys, ConstantIndices = ConstantIndices } }
	elseif Type == LbcConstantInteger then
		local IsNeg = NextByte() ~= 0
		local Magnitude = NextVarInt64()
		return { Type = Type, Value = IsNeg and -Magnitude or Magnitude }
	elseif Type == LbcConstantClassShape then
		local ClassName = NextVarInt()
		local PrivateFieldCount = NextByte()
		local PrivateMethodCount = NextByte()
		local PropertyCount = NextVarInt()
		local MethodCount = NextVarInt()
		local MemberCount = PropertyCount - PrivateFieldCount + MethodCount - PrivateMethodCount
		local Members = ctablecreate(MemberCount)

		for I = 1, MemberCount do
			Members[I] = NextVarInt()
		end

		return {
			Type = Type,
			Value = {
				ClassName = ClassName,
				PrivateFieldCount = PrivateFieldCount,
				PrivateMethodCount = PrivateMethodCount,
				PropertyCount = PropertyCount,
				MethodCount = MethodCount,
				Members = Members,
			},
		}
	elseif Type ~= 0 then
		error("Unrecognized constant type: " .. ctostring(Type))
	end

	return { Type = Type }
end

local function ReadProtoSource(StringTable)
	local ProtoSourceId = NextVarInt()

	return StringTable[ProtoSourceId] or InvSrc
end

local function ReadLineInfo(Proto)
	Proto.LineInfoCompKey = NextByte()

	local LineInterval = 2 ^ Proto.LineInfoCompKey
	local SizeCode2 = Proto.SizeCode
	local SmallLineInfo = ctablecreate(SizeCode2)
	local LastOffset = 0

	if Offset + SizeCode2 > CurrentBufferLen then
		error("Truncated SmallLineInfo at " .. Offset)
	end
	for I = 1, SizeCode2 do
		LastOffset = cbit32band(LastOffset + cbufferreadu8(Buf, Offset), 0xFF)
		Offset = Offset + 1
		SmallLineInfo[I] = LastOffset
	end

	local Intervals = cmathfloor((SizeCode2 - 1) / LineInterval) + 1
	local LargeLineInfo = ctablecreate(Intervals)
	local LastLine = 0

	if Offset + Intervals * 4 > CurrentBufferLen then
		error("Truncated LargeLineInfo at " .. Offset)
	end
	for I = 1, Intervals do
		LastLine = LastLine + cbufferreadi32(Buf, Offset)
		Offset = Offset + 4
		LargeLineInfo[I] = LastLine
	end

	Proto.InstructionLines = ctablecreate(Proto.SizeCode)

	for Pc = 1, Proto.SizeCode do
		local IntervalIndex = cmathfloor((Pc - 1) / LineInterval) + 1
		Proto.InstructionLines[Pc] = LargeLineInfo[IntervalIndex] + SmallLineInfo[Pc]
	end
end

local function SkipLineInfo(Proto)
	Proto.LineInfoCompKey = NextByte()

	local LineInterval = 2 ^ Proto.LineInfoCompKey
	local SizeCode2 = Proto.SizeCode

	if Offset + SizeCode2 > CurrentBufferLen then
		error("Truncated SmallLineInfo at " .. Offset)
	end
	Offset = Offset + SizeCode2

	local Intervals = cmathfloor((SizeCode2 - 1) / LineInterval) + 1
	if Offset + Intervals * 4 > CurrentBufferLen then
		error("Truncated LargeLineInfo at " .. Offset)
	end
	Offset = Offset + Intervals * 4

	Proto.InstructionLines = nil
end

local function ReadProtoData(Proto, StringTable, ProtoTableRef, Version, Lean)
	local ProtoStartOffset
	local SerializedProtoSize
	if Version >= 12 then
		SerializedProtoSize = NextVarInt()
		ProtoStartOffset = Offset
		Proto.SerializedSize = SerializedProtoSize
	end

	Proto.MaxStackSize = NextByte()
	Proto.NumParams = NextByte()
	Proto.NumUpvalues = NextByte()
	Proto.IsVarArg = NextByte() ~= 0
	Proto.Flags = 0
	Proto.TypeInfo = {}

	if Version >= 4 then
		Proto.Flags = NextByte()
		local TypeSize = NextVarInt()
		Proto.TypeInfo = TypeSize > 0 and ctablecreate(TypeSize) or {}
		for I = 1, TypeSize do
			Proto.TypeInfo[I] = NextByte()
		end
	end

	Proto.SizeCode = NextVarInt()
	local SizeCode = Proto.SizeCode
	Proto.CodeTable = ctablecreate(SizeCode)

	local Needed = SizeCode * 4
	if Offset + Needed > CurrentBufferLen then
		error("Truncated code table: need " .. Needed .. " bytes at " .. Offset)
	end
	local Ct = Proto.CodeTable
	for I = 1, SizeCode do
		Ct[I] = cbufferreadu32(Buf, Offset)
		Offset = Offset + 4
	end

	Proto.SizeConsts = NextVarInt()
	Proto.KTable = ctablecreate(Proto.SizeConsts)

	for I = 1, Proto.SizeConsts do
		Proto.KTable[I] = Disassembler.ReadConstant(StringTable)
	end

	Proto.SizeProtos = NextVarInt()
	Proto.PTable = Proto.SizeProtos > 0 and ctablecreate(Proto.SizeProtos) or {}

	for I = 1, Proto.SizeProtos do
		Proto.PTable[I] = ProtoTableRef[NextVarInt() + 1]
	end

	Proto.LineDefined = NextVarInt()
	Proto.Source = ReadProtoSource(StringTable)

	if NextByte() == 1 then
		if Lean then
			SkipLineInfo(Proto)
		else
			ReadLineInfo(Proto)
		end
	else
		Proto.InstructionLines = nil
	end

	if NextByte() == 1 then
		local SizeLocals = NextVarInt()
		local Locs = SizeLocals > 0 and ctablecreate(SizeLocals) or {}
		Proto.Locals = Locs
		for Index = 1, SizeLocals do
			Locs[Index] = {
				Name = StringTable[NextVarInt()] or "invalid_local_name",
				StartPC = NextVarInt(),
				EndPC = NextVarInt(),
				Register = NextByte(),
			}
		end
		local SizeUpvals = NextVarInt()
		local Upvs = SizeUpvals > 0 and ctablecreate(SizeUpvals) or {}
		Proto.UpvalNames = Upvs
		for Index = 1, SizeUpvals do
			Upvs[Index] = StringTable[NextVarInt()] or "invalid_upval_name"
		end
	end

	if Version >= 11 then
		local FeedbackSize = NextVarInt()
		Proto.Feedback = FeedbackSize > 0 and ctablecreate(FeedbackSize) or {}
		for I = 1, FeedbackSize do
			Proto.Feedback[I] = {
				Type = NextByte(),
				Pc = NextVarInt(),
			}
		end
	end

	if Version >= 12 and ProtoStartOffset then
		local ProtoEndOffset = ProtoStartOffset + SerializedProtoSize
		if ProtoEndOffset > CurrentBufferLen then
			error("Serialized proto exceeds bytecode buffer")
		end
		if Offset > ProtoEndOffset then
			error("Serialized proto was read past its size prefix")
		end
		Offset = ProtoEndOffset
	end
end

local ValidTypesVersions = { [0] = true, [1] = true, [2] = true, [3] = true }

local function DeserializeInternal(Version, Lean)
	local TypesVersion = 0
	if Version >= 4 then
		TypesVersion = NextByte()
	end

	if not ValidTypesVersions[TypesVersion] then
		error("Invalid types version (types version: " .. ctostring(TypesVersion) .. ")")
	end

	local SizeStrings = NextVarInt()
	local StringTable = ctablecreate(SizeStrings)

	for I = 1, SizeStrings do
		StringTable[I] = NextString()
	end

	if TypesVersion == 3 then
		while NextByte() ~= 0 do
		end
	end

	local SizeProtos = NextVarInt()
	local ProtoTable = ctablecreate(SizeProtos)

	for I = 1, SizeProtos do
		ProtoTable[I] = CreateEmptyProto()
		ProtoTable[I].ProtoIndex = I - 1
	end

	for I = 1, SizeProtos do
		ReadProtoData(ProtoTable[I], StringTable, ProtoTable, Version, Lean)
	end

	local MainProtoId = NextVarInt() + 1

	if MainProtoId > #ProtoTable then
		error("Index " .. MainProtoId .. " out of range for ProtoTable with length " .. #ProtoTable)
	end

	return ProtoTable[MainProtoId], ProtoTable, StringTable, Version, TypesVersion
end

Deserialize = function(InputBytecode, Lean)
	Buf = cbufferfromstring(InputBytecode)
	Offset = 0
	CurrentBufferLen = cbufferlen(Buf)

	local Version = NextByte()

	if (Version >= LbcVersionMin and Version <= Constants.LbcVersionMax) or Version == LbcVersionClasses then
		return DeserializeInternal(Version, Lean)
	else
		return error("Unsupported bytecode version: " .. ctostring(Version))
	end
end

local OpLowCache = {}

local function GetOpLow(LuauVersion, IsFromRoblox)
	local Key = IsFromRoblox and (LuauVersion + 1000) or LuauVersion
	local Item = OpLowCache[Key]
	if Item then
		return Item[1], Item[2], Item[3]
	end
	local Map = OpInfoMaps[LuauVersion]
	local Names, Aux, Ids = ctablecreate(256), ctablecreate(256, false), ctablecreate(256)
	for Low = 0, 255 do
		local Num = IsFromRoblox and Low or ((Low * 227) % 256)
		local Info = Map[Num]
		local Name = Info and Info.Name or "UNKNOWN"
		Names[Low + 1] = Name
		Ids[Low + 1] = Opid[Name] or OpUnsup
		Aux[Low + 1] = (Info and Info.Aux) and true or false
	end
	OpLowCache[Key] = { Names, Aux, Ids }
	return Names, Aux, Ids
end

local function BuildInstructionRecords(Proto)
	local Lines = Proto.RawProto.InstructionLines
	local Count = Proto.OpCount
	local Out = ctablecreate(Count)
	local Names, Pcs, Words, Auxs = Proto.OpNames, Proto.OpPcs, Proto.OpWords, Proto.OpAux
	local IsFromRoblox = Proto.FromRoblox
	for Index = 1, Count do
		local Raw = Words[Index]
		local Pc = Pcs[Index]
		local OpcodeNum = IsFromRoblox and cbit32band(Raw, 0xFF) or cbit32band(Raw * 227, 0xFF)
		local BxV = cbit32rshift(Raw, 16)
		local Rec = {
			Name = Names[Index],
			Opcode = OpcodeNum,
			A = cbit32band(cbit32rshift(Raw, 8), 0xFF),
			B = cbit32band(cbit32rshift(Raw, 16), 0xFF),
			C = cbit32band(cbit32rshift(Raw, 24), 0xFF),
			Bx = BxV,
			SBx = BxV >= 0x8000 and BxV - 0x10000 or BxV,
			SAx = cbit32rshift(Raw, 8),
			Line = Lines and Lines[Pc] or -1,
			Pc = Pc,
		}
		local Aux = Auxs[Index]
		if Aux ~= nil then
			Rec.Aux = Aux
		end
		Out[Index] = Rec
	end
	return Out
end

ReadProto = function(Proto, Depth, ProtoTable, StringTable, LuauVersion, IsFromRoblox, Cache)
	if Cache then
		local Hit = Cache[Proto]
		if Hit then
			return Hit
		end
	end
	if not OpInfoMaps[LuauVersion] then
		error("Unsupported Luau version for disassembly: " .. ctostring(LuauVersion))
	end

	local ProtoIndex = Proto.ProtoIndex

	local Names, AuxFlags, IdsByLow = GetOpLow(LuauVersion, IsFromRoblox)
	local CodeTable = Proto.CodeTable
	local CodeTableLen = #CodeTable
	local OpNames, OpPcs, OpWords = ctablecreate(CodeTableLen), ctablecreate(CodeTableLen), ctablecreate(CodeTableLen)
	local OpAux, OpIds2 = ctablecreate(CodeTableLen), ctablecreate(CodeTableLen)
	local Count = 0
	local CurrentPc = 1
	while CurrentPc <= CodeTableLen do
		local Raw = CodeTable[CurrentPc]
		local Low = Raw % 256 + 1
		Count = Count + 1
		OpNames[Count] = Names[Low]
		OpIds2[Count] = IdsByLow[Low]
		OpPcs[Count] = CurrentPc
		OpWords[Count] = Raw
		if AuxFlags[Low] then
			CurrentPc = CurrentPc + 1
			OpAux[Count] = CurrentPc <= CodeTableLen and CodeTable[CurrentPc] or "Missing AUX value"
		end
		CurrentPc = CurrentPc + 1
	end

	local ProtoOutput = {
		ProtoIndex = ProtoIndex,
		Flags = Proto.Flags,
		LineDefined = Proto.LineDefined,
		Source = Proto.Source,
		NumParams = Proto.NumParams,
		IsVarArg = Proto.IsVarArg,
		MaxStackSize = Proto.MaxStackSize,
		Constants = Proto.KTable,
		Protos = {},
		RawProto = Proto,
		OpNames = OpNames,
		OpIds = OpIds2,
		OpPcs = OpPcs,
		OpWords = OpWords,
		OpAux = OpAux,
		OpCount = Count,
		FromRoblox = IsFromRoblox,
	}
	if Cache then
		Cache[Proto] = ProtoOutput
	end

	local PTable = Proto.PTable
	local PTableLen = #PTable
	local ProtoOut = ProtoOutput.Protos
	for Index = 1, PTableLen do
		ProtoOut[Index] = ReadProto(PTable[Index], Depth + 1, ProtoTable, StringTable, LuauVersion, IsFromRoblox, Cache)
	end

	return ProtoOutput
end

return {
	BuildInstructionRecords = BuildInstructionRecords,
	Deserialize = Deserialize,
	ReadProto = ReadProto,
}
end)()

modules["NativeInfo"] = (function()
local Constants = modules["Constants"]

local LbcConstantClosure = Constants.LbcConstantClosure

local function IsSimpleMetadataName(Name)
	return ctype(Name) == "string" and Name:match("^[%a_][%w_]*$") ~= nil
end

local function BuildNativeFunctionNames(NativeProtoIndices, MainProto, ProtoTable, DisassembledProtos)
	local ParentNames = {}
	if #NativeProtoIndices > 0 then
		for _, Parent in cipairs(DisassembledProtos or {}) do
			local Raw = Parent.RawProto
			local OpNames, OpWords, OpPcs = Parent.OpNames, Parent.OpWords, Parent.OpPcs
			for Ii = 1, Parent.OpCount do
				local Name = OpNames[Ii]
				local Word = OpWords[Ii]
				local ChildIndex
				if Name == "NEWCLOSURE" then
					local Child = Raw.PTable and Raw.PTable[(Word // 65536) + 1]
					ChildIndex = Child and Child.ProtoIndex
				elseif Name == "DUPCLOSURE" then
					local Constant = Raw.KTable and Raw.KTable[(Word // 65536) + 1]
					if Constant and Constant.Type == LbcConstantClosure then
						ChildIndex = Constant.Value
					end
				end
				if ChildIndex ~= nil and Raw.Locals then
					local InstrA, InstrPc = (Word // 256) % 256, OpPcs[Ii]
					for Index = #Raw.Locals, 1, -1 do
						local Local = Raw.Locals[Index]
						if
							Local.Register == InstrA
							and Local.StartPC <= InstrPc
							and InstrPc <= Local.EndPC
							and IsSimpleMetadataName(Local.Name)
						then
							ParentNames[ChildIndex] = {
								Name = Local.Name,
								NameSource = "parent debug local",
								ParentProtoIndex = Parent.ProtoIndex,
							}
							break
						end
					end
				end
			end
		end
	end

	local Names = {}
	for _, ProtoIndex in cipairs(NativeProtoIndices) do
		local Proto = ProtoTable[ProtoIndex + 1]
		local Name, NameSource, ParentProtoIndex
		if Proto and IsSimpleMetadataName(Proto.Source) then
			Name, NameSource = Proto.Source, "prototype source name"
		elseif ParentNames[ProtoIndex] then
			local ParentName = ParentNames[ProtoIndex]
			Name, NameSource = ParentName.Name, ParentName.NameSource
			ParentProtoIndex = ParentName.ParentProtoIndex
		elseif Proto and Proto == MainProto then
			Name, NameSource = "main", "main prototype"
		else
			Name, NameSource = "anonymous_function_" .. ctostring(ProtoIndex), "fallback"
		end
		Names[#Names + 1] = {
			ProtoIndex = ProtoIndex,
			FunctionName = Name,
			NameSource = NameSource,
			ParentProtoIndex = ParentProtoIndex,
		}
	end
	return Names
end

local function BuildNativeInfo(MainProto, ProtoTable, LuauVersion, DisassembledProtos)
	local LpfNativeModule = 1
	local LpfNativeCold = 2
	local LpfNativeFunction = 4
	local LpfInlinable = 8
	local FlagsAvailable = LuauVersion >= 4
	local IsNativeModule, HasNativeFunction
	local NativeFunctionProtoIndices, NativeColdProtoIndices, InlinableProtoIndices = {}, {}, {}
	if FlagsAvailable then
		local MainFlags = MainProto and MainProto.Flags or 0
		IsNativeModule = cbit32band(MainFlags, LpfNativeModule) ~= 0
		HasNativeFunction = cbit32band(MainFlags, LpfNativeFunction) ~= 0
		for Index = 1, #ProtoTable do
			local Proto = ProtoTable[Index]
			local Flags = Proto.Flags or 0
			if cbit32band(Flags, LpfNativeFunction) ~= 0 then
				NativeFunctionProtoIndices[#NativeFunctionProtoIndices + 1] = Proto.ProtoIndex
				HasNativeFunction = true
			end
			if cbit32band(Flags, LpfNativeCold) ~= 0 then
				NativeColdProtoIndices[#NativeColdProtoIndices + 1] = Proto.ProtoIndex
			end
			if cbit32band(Flags, LpfInlinable) ~= 0 then
				InlinableProtoIndices[#InlinableProtoIndices + 1] = Proto.ProtoIndex
			end
		end
	end
	return {
		BytecodeVersion = LuauVersion,
		FlagsAvailable = FlagsAvailable,
		IsNativeModule = IsNativeModule,
		HasNativeFunction = HasNativeFunction,
		NativeFunctionProtoIndices = NativeFunctionProtoIndices,
		NativeFunctionProtoNames = BuildNativeFunctionNames(
			NativeFunctionProtoIndices,
			MainProto,
			ProtoTable,
			DisassembledProtos
		),
		NativeColdProtoIndices = NativeColdProtoIndices,
		InlinableProtoIndices = InlinableProtoIndices,
		RuntimeNativeCodeStatus = "not encoded in bytecode flags",
	}
end

local OptimizationDefaultLevel = 2

return {
	BuildNativeInfo = BuildNativeInfo,
	IsSimpleMetadataName = IsSimpleMetadataName,
	OptimizationDefaultLevel = OptimizationDefaultLevel,
}
end)()

modules["OptimizationInfo"] = (function()
local Builtins = modules["Builtins"]
local Constants = modules["Constants"]
local NativeInfo = modules["NativeInfo"]

local BuiltInFunctionsMap = Builtins.BuiltInFunctionsMap
local LbcConstantImport = Constants.LbcConstantImport
local LbcConstantNumber = Constants.LbcConstantNumber
local LbcConstantString = Constants.LbcConstantString
local LbcConstantVector = Constants.LbcConstantVector
local LbcConstantVectorDouble = Constants.LbcConstantVectorDouble
local IsSimpleMetadataName = NativeInfo.IsSimpleMetadataName
local OptimizationDefaultLevel = NativeInfo.OptimizationDefaultLevel

local OptimizationOpEvidence = {
	GETIMPORT = "GETIMPORT",
	DUPCLOSURE = "DUPCLOSURE",
	FASTCALL = "FASTCALL",
	FASTCALL1 = "FASTCALL",
	FASTCALL2 = "FASTCALL",
	FASTCALL2K = "FASTCALL",
	FASTCALL3 = "FASTCALL",
	FORGPREP_NEXT = "FORGPREP_NEXT",
	FORGPREP_INEXT = "FORGPREP_INEXT",
	ADDK = "ConstantOperand",
	SUBK = "ConstantOperand",
	MULK = "ConstantOperand",
	DIVK = "ConstantOperand",
	MODK = "ConstantOperand",
	POWK = "ConstantOperand",
	IDIVK = "ConstantOperand",
	SUBRK = "ConstantOperand",
	DIVRK = "ConstantOperand",
	ANDK = "ConstantOperand",
	ORK = "ConstantOperand",
	JUMPXEQKNIL = "JUMPXEQK",
	JUMPXEQKB = "JUMPXEQK",
	JUMPXEQKN = "JUMPXEQK",
	JUMPXEQKS = "JUMPXEQK",
}

local OptimizationJumpOps = {
	JUMP = true,
	JUMPBACK = true,
	JUMPIF = true,
	JUMPIFNOT = true,
	JUMPIFEQ = true,
	JUMPIFLE = true,
	JUMPIFLT = true,
	JUMPIFNOTEQ = true,
	JUMPIFNOTLE = true,
	JUMPIFNOTLT = true,
	JUMPXEQKNIL = true,
	JUMPXEQKB = true,
	JUMPXEQKN = true,
	JUMPXEQKS = true,
	FORNPREP = true,
	FORNLOOP = true,
	FORGPREP = true,
	FORGPREP_NEXT = true,
	FORGPREP_INEXT = true,
	FORGLOOP = true,
}

local OptimizationFoldedJumpOps = {
	JUMP = true,
	JUMPIF = true,
	JUMPIFNOT = true,
	JUMPIFEQ = true,
	JUMPIFLE = true,
	JUMPIFLT = true,
	JUMPIFNOTEQ = true,
	JUMPIFNOTLE = true,
	JUMPIFNOTLT = true,
	JUMPXEQKNIL = true,
	JUMPXEQKB = true,
	JUMPXEQKN = true,
	JUMPXEQKS = true,
}

local FoldableBuiltinArity = {
	["math.abs"] = { 1, 1 },
	["math.acos"] = { 1, 1 },
	["math.asin"] = { 1, 1 },
	["math.atan"] = { 1, 1 },
	["math.ceil"] = { 1, 1 },
	["math.cosh"] = { 1, 1 },
	["math.cos"] = { 1, 1 },
	["math.deg"] = { 1, 1 },
	["math.exp"] = { 1, 1 },
	["math.floor"] = { 1, 1 },
	["math.log10"] = { 1, 1 },
	["math.rad"] = { 1, 1 },
	["math.sinh"] = { 1, 1 },
	["math.sin"] = { 1, 1 },
	["math.sqrt"] = { 1, 1 },
	["math.tanh"] = { 1, 1 },
	["math.tan"] = { 1, 1 },
	["math.sign"] = { 1, 1 },
	["math.round"] = { 1, 1 },
	["math.isnan"] = { 1, 1 },
	["math.isinf"] = { 1, 1 },
	["math.isfinite"] = { 1, 1 },
	["math.atan2"] = { 2, 2 },
	["math.fmod"] = { 2, 2 },
	["math.pow"] = { 2, 2 },
	["math.log"] = { 1, 2 },
	["math.max"] = { 1, 3 },
	["math.min"] = { 1, 3 },
	["vector"] = { 2, 3 },
}

local FoldedMathConstants = { pi = true, huge = true }

local function OptimizationLoadsNumber(Proto, Constants2, Index, Register)
	local Name = Proto.OpNames[Index]
	if not Name then
		return false
	end
	local Word = Proto.OpWords[Index]
	if (Word // 256) % 256 ~= Register then
		return false
	end
	if Name == "LOADN" then
		return true
	end
	if Name == "LOADK" then
		local Constant = Constants2[(Word // 65536) + 1]
		return Constant ~= nil and Constant.Type == LbcConstantNumber
	end
	return false
end

local function OptimizationFoldableCall(Proto, Constants2, Index, IsJumpTarget)
	local OpNames, OpWords, OpPcs = Proto.OpNames, Proto.OpWords, Proto.OpPcs
	local Name = OpNames[Index]
	local Aux = Proto.OpAux[Index]
	local Word = OpWords[Index]
	local InstrA = (Word // 256) % 256
	local InstrB = (Word // 65536) % 256
	local Registers2
	local ArgumentCount
	if Name == "FASTCALL1" then
		Registers2 = { InstrB }
		ArgumentCount = 1
	elseif ctype(Aux) ~= "number" then
		return nil
	elseif Name == "FASTCALL2" then
		Registers2 = { InstrB, cbit32band(Aux, 0xFF) }
		ArgumentCount = 2
	elseif Name == "FASTCALL2K" then
		local Constant = Constants2[Aux + 1]
		if not (Constant and Constant.Type == LbcConstantNumber) then
			return nil
		end
		Registers2 = { InstrB }
		ArgumentCount = 2
	elseif Name == "FASTCALL3" then
		Registers2 = { InstrB, cbit32band(Aux, 0xFF), cbit32band(cbit32rshift(Aux, 8), 0xFF) }
		ArgumentCount = 3
	else
		return nil
	end

	local BuiltinName = BuiltInFunctionsMap[InstrA]
	local Arity = BuiltinName and FoldableBuiltinArity[BuiltinName]
	if not Arity or ArgumentCount < Arity[1] or ArgumentCount > Arity[2] then
		return nil
	end

	local First = Registers2[1]
	local FallbackIndex = Index + 1
	if Name == "FASTCALL2K" then
		local ReloadName = OpNames[FallbackIndex]
		if
			not ReloadName
			or (ReloadName ~= "LOADK" and ReloadName ~= "LOADN")
			or (OpWords[FallbackIndex] // 256) % 256 ~= First + 1
		then
			return nil
		end
		FallbackIndex = FallbackIndex + 1
	end
	local FallbackName = OpNames[FallbackIndex]
	if
		First < 1
		or not FallbackName
		or (OpWords[FallbackIndex] // 256) % 256 ~= First - 1
		or IsJumpTarget[OpPcs[Index]]
	then
		return nil
	end
	for Position = 1, #Registers2 do
		if Registers2[Position] ~= First + Position - 1 then
			return nil
		end
		local LoadIndex = Index - #Registers2 + Position - 1
		if not OptimizationLoadsNumber(Proto, Constants2, LoadIndex, Registers2[Position]) then
			return nil
		end
		if Position > 1 and IsJumpTarget[OpPcs[LoadIndex]] then
			return nil
		end
	end
	return BuiltinName
end

local function OptimizationReadTypeInfoHeader(Bytes)
	local Size = #Bytes
	if Size == 0 then
		return nil
	end
	local Position = 1
	local function ReadVarInt()
		local Result, Shift = 0, 0
		while true do
			local Byte = Bytes[Position]
			if Byte == nil then
				return nil
			end
			Position = Position + 1
			Result = cbit32bor(Result, cbit32lshift(cbit32band(Byte, 0x7F), Shift))
			if Byte < 0x80 then
				return Result
			end
			Shift = Shift + 7
			if Shift > 28 then
				return nil
			end
		end
	end
	local FunctionBytes = ReadVarInt()
	local UpvalueCount = FunctionBytes and ReadVarInt()
	local LocalCount = UpvalueCount and ReadVarInt()
	if not LocalCount or Position - 1 + FunctionBytes + UpvalueCount > Size then
		return nil
	end
	return FunctionBytes, UpvalueCount, LocalCount
end

local function OptimizationScanProto(Proto, Acc, TypesVersion)
	local OpNames, OpPcs, OpWords, OpAux = Proto.OpNames, Proto.OpPcs, Proto.OpWords, Proto.OpAux
	local Constants2 = Proto.Constants or {}
	local Count = Proto.OpCount

	for _, Constant in cipairs(Constants2) do
		if Constant.Type == LbcConstantString then
			if Constant.Value == "getfenv" or Constant.Value == "setfenv" then
				Acc.FenvNamesPresent = true
			end
		elseif Constant.Type == LbcConstantVector or Constant.Type == LbcConstantVectorDouble then
			Acc.VectorConstants = Acc.VectorConstants + 1
		elseif Constant.Type == LbcConstantImport and ctype(Constant.Value) == "number" then
			if cbit32rshift(Constant.Value, 30) == 2 then
				local Root = Constants2[cbit32band(cbit32rshift(Constant.Value, 20), 1023) + 1]
				local Member = Constants2[cbit32band(cbit32rshift(Constant.Value, 10), 1023) + 1]
				if
					Root
					and Member
					and Root.Type == LbcConstantString
					and Member.Type == LbcConstantString
					and Root.Value == "math"
					and FoldedMathConstants[Member.Value]
				then
					Acc.UnfoldedMathConstants[Member.Value] = true
				end
			end
		end
	end

	local RawProto = Proto.RawProto
	if RawProto and TypesVersion and TypesVersion >= 3 then
		local FunctionBytes, UpvalueTypes = OptimizationReadTypeInfoHeader(RawProto.TypeInfo or {})
		if FunctionBytes and FunctionBytes > 0 then
			Acc.FunctionTypeProtos = Acc.FunctionTypeProtos + 1
		end
		if (RawProto.NumUpvalues or 0) > 0 then
			if UpvalueTypes and UpvalueTypes > 0 then
				Acc.UpvalueProtosTyped = Acc.UpvalueProtosTyped + 1
			else
				Acc.UpvalueProtosUntyped = Acc.UpvalueProtosUntyped + 1
			end
		end
	end

	local IndexByPc = ctablecreate(Count > 0 and (OpPcs[Count] + 2) or 0)
	local IsJumpTarget, HasLongJump = {}, false
	for Index = 1, Count do
		local Name = OpNames[Index]
		local Pc = OpPcs[Index]
		IndexByPc[Pc] = Index
		if Name == "JUMPX" then
			HasLongJump = true
		end
		if OptimizationJumpOps[Name] then
			local Bx = OpWords[Index] // 65536
			IsJumpTarget[Pc + 1 + (Bx >= 0x8000 and Bx - 0x10000 or Bx)] = true
		end
	end
	if HasLongJump then
		Acc.LongJumpProtosSkipped = Acc.LongJumpProtosSkipped + 1
	end

	for Index = 1, Count do
		local Name = OpNames[Index]

		local Kind = OptimizationOpEvidence[Name]
		if Kind then
			Acc[Kind] = Acc[Kind] + 1
		end

		if Name == "GETGLOBAL" or Name == "SETGLOBAL" then
			local Aux = OpAux[Index]
			local Constant = ctype(Aux) == "number" and Constants2[Aux + 1]
			if Constant and Constant.Type == LbcConstantString then
				if Name == "SETGLOBAL" then
					Acc.GlobalWrites[Constant.Value] = true
				elseif Aux < 1024 and #Constants2 < 32768 then
					Acc.GlobalReads[Constant.Value] = (Acc.GlobalReads[Constant.Value] or 0) + 1
				end
			end
		elseif
			Name == "MINUS"
			and Index > 1
			and (OpWords[Index] // 65536) % 256 > (OpWords[Index] // 256) % 256
			and not IsJumpTarget[OpPcs[Index]]
			and OptimizationLoadsNumber(Proto, Constants2, Index - 1, (OpWords[Index] // 65536) % 256)
		then
			Acc.NegatedLiteral = Acc.NegatedLiteral + 1
		elseif not HasLongJump and OptimizationFoldedJumpOps[Name] then
			local Bx = OpWords[Index] // 65536
			local TargetIndex = IndexByPc[OpPcs[Index] + 1 + (Bx >= 0x8000 and Bx - 0x10000 or Bx)]
			local TargetName = TargetIndex and OpNames[TargetIndex]
			if TargetName then
				if TargetName == "JUMP" and OpWords[TargetIndex] // 65536 < 0x8000 then
					Acc.UnfoldedJumpChains = Acc.UnfoldedJumpChains + 1
				elseif Name == "JUMP" and TargetName == "RETURN" then
					Acc.JumpToReturn = Acc.JumpToReturn + 1
				end
			end
		elseif Name == "FASTCALL1" or Name == "FASTCALL2" or Name == "FASTCALL2K" or Name == "FASTCALL3" then
			if not HasLongJump then
				local Folded = OptimizationFoldableCall(Proto, Constants2, Index, IsJumpTarget)
				if Folded then
					Acc.SurvivingFoldableBuiltins[Folded] = (Acc.SurvivingFoldableBuiltins[Folded] or 0) + 1
				end
			end
		end
	end
end

local function OptimizationSortedKeys(Set)
	local Keys = {}
	for Key in cpairs(Set) do
		Keys[#Keys + 1] = Key
	end
	ctablesort(Keys)
	return Keys
end

local function OptimizationSafeNames(Names)
	local Safe = {}
	for Index, Name in cipairs(Names) do
		Safe[Index] = IsSimpleMetadataName(Name) and Name or "?"
	end
	return Safe
end

local function OptimizationNameList(Names, Limit)
	Limit = Limit or 8
	if #Names <= Limit then
		return ctableconcat(Names, ", ")
	end
	return ctableconcat(Names, ", ", 1, Limit) .. cstringformat(", ... (+%d more)", #Names - Limit)
end

local function OptimizationCountText(Pairs)
	local Parts = {}
	for _, Pair in cipairs(Pairs) do
		if Pair[2] > 0 then
			Parts[#Parts + 1] = Pair[1] .. "=" .. ctostring(Pair[2])
		end
	end
	return ctableconcat(Parts, ", ")
end

local function BuildOptimizationInfo(DisassembledProtos, LuauVersion, NativeInfo2, TypesVersion)
	local Acc = {
		GETIMPORT = 0,
		DUPCLOSURE = 0,
		FASTCALL = 0,
		FORGPREP_NEXT = 0,
		FORGPREP_INEXT = 0,
		ConstantOperand = 0,
		JUMPXEQK = 0,
		UnfoldedJumpChains = 0,
		JumpToReturn = 0,
		NegatedLiteral = 0,
		VectorConstants = 0,
		FenvNamesPresent = false,
		FunctionTypeProtos = 0,
		UpvalueProtosTyped = 0,
		UpvalueProtosUntyped = 0,
		LongJumpProtosSkipped = 0,
		SurvivingFoldableBuiltins = {},
		UnfoldedMathConstants = {},
		GlobalReads = {},
		GlobalWrites = {},
	}
	for _, Proto in cipairs(DisassembledProtos or {}) do
		OptimizationScanProto(Proto, Acc, TypesVersion)
	end

	local UnwrittenGlobals = {}
	for Name in cpairs(Acc.GlobalReads) do
		if not Acc.GlobalWrites[Name] then
			UnwrittenGlobals[Name] = true
		end
	end
	local UnwrittenNames = OptimizationSortedKeys(UnwrittenGlobals)
	local FoldableNames = OptimizationSortedKeys(Acc.SurvivingFoldableBuiltins)
	local FoldableTotal = 0
	for _, Count in cpairs(Acc.SurvivingFoldableBuiltins) do
		FoldableTotal = FoldableTotal + Count
	end
	local MathConstantNames = OptimizationSortedKeys(Acc.UnfoldedMathConstants)

	local IsNativeModule = NativeInfo2 and NativeInfo2.IsNativeModule == true
	local HasNativeFunction = NativeInfo2 and NativeInfo2.HasNativeFunction == true

	local Reasons = {}
	local function AddReason(Constraint, Strength, Text)
		Reasons[#Reasons + 1] = { Constraint = Constraint, Strength = Strength, Text = Text }
	end

	local Lower, Upper = 0, OptimizationDefaultLevel

	if not Acc.FenvNamesPresent then
		if FoldableTotal > 0 then
			Upper = cmathmin(Upper, 1)
			AddReason(
				"<=1",
				"proof",
				cstringformat(
					"constant-argument builtin call(s) still use FASTCALL (%s); level 2 folds them",
					OptimizationNameList(FoldableNames)
				)
			)
		end
		if #MathConstantNames > 0 then
			Upper = cmathmin(Upper, 1)
			AddReason(
				"<=1",
				"proof",
				"GETIMPORT math."
					.. ctableconcat(MathConstantNames, ", math.")
					.. " is not folded to a constant; level 2 folds library constants"
			)
		end
	end

	if Acc.UnfoldedJumpChains > 0 or Acc.JumpToReturn > 0 then
		Upper = 0
		AddReason(
			"==0",
			"proof",
			cstringformat(
				"unfolded jumps (%d jump-to-JUMP, %d JUMP-to-RETURN); foldJumps() only runs at level >= 1",
				Acc.UnfoldedJumpChains,
				Acc.JumpToReturn
			)
		)
	end

	if #UnwrittenNames >= 2 then
		Upper = 0
		AddReason(
			"==0",
			"proof",
			cstringformat(
				"GETGLOBAL of never-assigned globals (%s); level >= 1 imports them with GETIMPORT",
				OptimizationNameList(OptimizationSafeNames(UnwrittenNames))
			)
		)
	end

	local LevelOneText = OptimizationCountText({
		{ "GETIMPORT", Acc.GETIMPORT },
		{ "DUPCLOSURE", Acc.DUPCLOSURE },
		{ "FASTCALL", Acc.FASTCALL },
		{ "FORGPREP_NEXT", Acc.FORGPREP_NEXT },
		{ "FORGPREP_INEXT", Acc.FORGPREP_INEXT },
		{ "ConstantOperand", Acc.ConstantOperand },
		{ "JUMPXEQK", Acc.JUMPXEQK },
	})
	if LevelOneText ~= "" then
		Lower = 1
		if Upper < OptimizationDefaultLevel then
			AddReason(">=1", "proof", LevelOneText .. " are emitted only when optimizationLevel >= 1")
		end
	end

	local DefaultFacts = {}
	if HasNativeFunction then
		Lower = OptimizationDefaultLevel
		DefaultFacts[#DefaultFacts + 1] =
			"@native function flag: the compiler forces level 2 after reading hot comments"
	end
	if Acc.FunctionTypeProtos > 0 and Acc.UpvalueProtosUntyped > 0 and Acc.UpvalueProtosTyped == 0 then
		Lower = OptimizationDefaultLevel
		DefaultFacts[#DefaultFacts + 1] = "function type info is present but no upvalue types are serialized"
			.. " (typeInfoLevel 0), so buildTypeMap only ran because level >= 2"
	end
	if Lower > Upper then
		for _, Fact in cipairs(DefaultFacts) do
			AddReason("==" .. ctostring(OptimizationDefaultLevel), "proof", Fact)
		end
	end

	local StrongZero = Lower == 0 and (#UnwrittenNames == 1 or Acc.NegatedLiteral > 0)
	local StrongTwo = Upper == OptimizationDefaultLevel and (IsNativeModule or Acc.VectorConstants > 0)
	if StrongZero and #UnwrittenNames == 1 then
		AddReason(
			"==0",
			"strong",
			"GETGLOBAL of never-assigned global "
				.. OptimizationSafeNames(UnwrittenNames)[1]
				.. "; level >= 1 would import it"
		)
	end
	if StrongZero and Acc.NegatedLiteral > 0 then
		AddReason(
			"==0",
			"strong",
			cstringformat(
				"%d negated numeric literal(s) left as LOAD + MINUS; level >= 1 folds them",
				Acc.NegatedLiteral
			)
		)
	end
	if StrongZero and StrongTwo then
		if IsNativeModule then
			AddReason(
				"note",
				"note",
				"--!native module flag implies level 2 unless a later --!optimize lowered it;"
					.. " that disagrees with the level-0 hint, so the default is kept"
			)
		end
		if Acc.VectorConstants > 0 then
			AddReason(
				"note",
				"note",
				cstringformat(
					"%d vector constant(s) are a level 2 pass; that disagrees"
						.. " with the level-0 hint, so the default is kept",
					Acc.VectorConstants
				)
			)
		end
	end
	if IsNativeModule and Upper < OptimizationDefaultLevel and Lower <= Upper then
		AddReason(
			"note",
			"note",
			"--!native flag is present but the code was compiled at level "
				.. ctostring(Upper)
				.. ", so a later --!optimize "
				.. ctostring(Upper)
				.. " overrides it"
		)
	end

	local Conflict = Lower > Upper
	local Exact, BestGuess, Confidence
	if not Conflict then
		if Lower == Upper then
			Exact, BestGuess, Confidence = Lower, Lower, "exact"
		elseif StrongZero and not StrongTwo then
			BestGuess, Confidence = 0, "high"
		elseif Upper < OptimizationDefaultLevel then
			BestGuess, Confidence = Upper, "medium"
		else
			BestGuess, Confidence = OptimizationDefaultLevel, "default"
		end
	else
		Confidence = "conflict"
	end

	local function NeededDirective(Level)
		if Level ~= OptimizationDefaultLevel then
			return "--!optimize " .. ctostring(Level)
		end
		return nil
	end
	local Directive, GuessDirective
	if Exact ~= nil then
		Directive = NeededDirective(Exact)
	elseif BestGuess ~= nil and not Conflict then
		GuessDirective = NeededDirective(BestGuess)
	end

	return {
		BytecodeVersion = LuauVersion,
		InferenceAvailable = true,
		DefaultOptimizationLevel = OptimizationDefaultLevel,
		MinimumOptimizationLevel = Lower > 0 and Lower or nil,
		MaximumOptimizationLevel = Upper < OptimizationDefaultLevel and Upper or nil,
		ExactOptimizationLevel = Exact,
		BestGuessOptimizationLevel = BestGuess,
		Confidence = Confidence,
		Conflict = Conflict,
		Directive = Directive,
		GuessDirective = GuessDirective,
		Reasons = Reasons,
		Evidence = {
			FORGPREP_NEXT = Acc.FORGPREP_NEXT,
			FORGPREP_INEXT = Acc.FORGPREP_INEXT,
			GETIMPORT = Acc.GETIMPORT,
			DUPCLOSURE = Acc.DUPCLOSURE,
			FASTCALL = Acc.FASTCALL,
			ConstantOperand = Acc.ConstantOperand,
			JUMPXEQK = Acc.JUMPXEQK,
			UnfoldedJumpChains = Acc.UnfoldedJumpChains,
			JumpToReturn = Acc.JumpToReturn,
			NegatedLiteral = Acc.NegatedLiteral,
			UnwrittenGlobalNames = UnwrittenNames,
			SurvivingFoldableBuiltins = FoldableNames,
			UnfoldedMathConstants = MathConstantNames,
			VectorConstants = Acc.VectorConstants,
			FunctionTypeProtos = Acc.FunctionTypeProtos,
			UpvalueProtosTyped = Acc.UpvalueProtosTyped,
			UpvalueProtosUntyped = Acc.UpvalueProtosUntyped,
			FenvNamesPresent = Acc.FenvNamesPresent,
			LongJumpProtosSkipped = Acc.LongJumpProtosSkipped,
			IsNativeModule = IsNativeModule,
			HasNativeFunction = HasNativeFunction,
		},
		InferenceRule = "default level 2 unless compiler-gated code generation proves a lower level: see the rule list above the optimization scan",
	}
end

return {
	BuildOptimizationInfo = BuildOptimizationInfo,
}
end)()

modules["Disassembly"] = (function()
local Deserializer = modules["Deserializer"]
local Disassembler = modules["Disassembler"]
local NativeInfo = modules["NativeInfo"]
local OpcodeHandlers = modules["OpcodeHandlers"]
local Opcodes = modules["Opcodes"]
local OptimizationInfo = modules["OptimizationInfo"]

local BuildInstructionRecords = Deserializer.BuildInstructionRecords
local Deserialize = Deserializer.Deserialize
local ReadProto = Deserializer.ReadProto
local BuildNativeInfo = NativeInfo.BuildNativeInfo
local OptimizationDefaultLevel = NativeInfo.OptimizationDefaultLevel
local OpcodeHandlerMaps = OpcodeHandlers.OpcodeHandlerMaps
local OpInfoMaps = Opcodes.OpInfoMaps
local BuildOptimizationInfo = OptimizationInfo.BuildOptimizationInfo

local function DisassembleCore(Bytecode, IsFromRoblox, Lean)
	if cstringbyte(Bytecode, 1) == 0 then
		local SourceOutput = { {
			type = "source",
			content = cstringsub(Bytecode, 2),
		} }

		return SourceOutput, 0, -1, -1
	end

	local Ok, MainProto, ProtoTable, StringTable, LuauVersion, TypesVersion = pcall(Deserialize, Bytecode, Lean)

	if not Ok then
		error("Failed to deserialize bytecode: " .. ctostring(MainProto))
	end

	local DisassembledProtos = ctablecreate(#ProtoTable)
	local MainProtoData
	local ProtoTableLen = #ProtoTable
	local ReadCache = {}

	for Index = 1, ProtoTableLen do
		local Proto2 = ProtoTable[Index]
		local ProcessedProto = ReadProto(Proto2, 1, ProtoTable, StringTable, LuauVersion, IsFromRoblox, ReadCache)
		DisassembledProtos[Index] = ProcessedProto

		if Proto2 == MainProto then
			MainProtoData = ProcessedProto
		end
	end

	if not Lean then
		for Index = 1, ProtoTableLen do
			local Proto = DisassembledProtos[Index]
			Proto.Instructions = BuildInstructionRecords(Proto)
		end
	end

	local NativeInfo2 = BuildNativeInfo(MainProto, ProtoTable, LuauVersion, DisassembledProtos)
	local OptimizationInfo2 = BuildOptimizationInfo(DisassembledProtos, LuauVersion, NativeInfo2, TypesVersion)
	return {
		MainProto = MainProtoData,
		Protos = DisassembledProtos,
		ProtoCount = #ProtoTable,
		LuauVersion = LuauVersion,
		TypesVersion = TypesVersion,
		StringTable = StringTable,
		NativeInfo = NativeInfo2,
		OptimizationInfo = OptimizationInfo2,
	}
end

function Disassembler.Disassemble(Bytecode, IsFromRoblox)
	return DisassembleCore(Bytecode, IsFromRoblox, false)
end

function Disassembler.GetNativeInfo(Bytecode, IsFromRoblox)
	assert(ctype(Bytecode) == "string", "Disassembler.GetNativeInfo: expected string, got " .. ctype(Bytecode))
	local Metadata = DisassembleCore(Bytecode, IsFromRoblox == true, true)
	if Metadata.NativeInfo then
		return Metadata.NativeInfo
	end
	return {
		FlagsAvailable = false,
		IsNativeModule = nil,
		HasNativeFunction = nil,
		NativeFunctionProtoIndices = {},
		NativeFunctionProtoNames = {},
		NativeColdProtoIndices = {},
		InlinableProtoIndices = {},
		RuntimeNativeCodeStatus = "not encoded in bytecode flags",
		SourceOnlyInput = true,
	}
end

function Disassembler.GetOptimizationInfo(Bytecode, IsFromRoblox)
	assert(ctype(Bytecode) == "string", "Disassembler.GetOptimizationInfo: expected string, got " .. ctype(Bytecode))
	local Metadata = DisassembleCore(Bytecode, IsFromRoblox == true, true)
	if ctype(Metadata) == "table" and Metadata.OptimizationInfo then
		return Metadata.OptimizationInfo
	end
	return {
		BytecodeVersion = nil,
		InferenceAvailable = false,
		DefaultOptimizationLevel = OptimizationDefaultLevel,
		MinimumOptimizationLevel = nil,
		ExactOptimizationLevel = nil,
		BestGuessOptimizationLevel = nil,
		Confidence = "none",
		Conflict = false,
		Reasons = {},
		Evidence = { FORGPREP_NEXT = 0, FORGPREP_INEXT = 0 },
		InferenceRule = "no instruction stream available",
		SourceOnlyInput = true,
	}
end

function Disassembler.FancyDisassemble(Bytecode, ShoveIntoOneString, IsFromRoblox)
	ShoveIntoOneString = ShoveIntoOneString or false
	local OutputParts = {}

	local function PrintOrConcat(Text)
		if ShoveIntoOneString then
			OutputParts[#OutputParts + 1] = Text
		else
			print(Text)
		end
	end

	local StartBenchmark = os.clock()
	local Result = { pcall(Disassembler.Disassemble, Bytecode, IsFromRoblox) }
	local EndBenchmark = os.clock() - StartBenchmark

	if not Result[1] then
		PrintOrConcat("Disassembly failed: " .. ctostring(Result[2]))

		if ShoveIntoOneString then
			return ctableconcat(OutputParts, "\n")
		end

		return
	end

	local Metadata = Result[2]
	local DisassembledProtos = Metadata.Protos
	local ProtosCount = Metadata.ProtoCount
	local LuauVersion = Metadata.LuauVersion
	local TypesVersion = Metadata.TypesVersion
	local StringTable = Metadata.StringTable

	PrintOrConcat("-- Disassembled with 0x1437's disassembler")
	PrintOrConcat("-- https://github.com/0x1437/Luau-Bytecode-Diassembler")
	PrintOrConcat("-- Inspired by @plusgiant5's Konstant Disassembler")
	PrintOrConcat("-- Disassembled on " .. os.date("%Y-%m-%d %H:%M:%S", os.time()))
	PrintOrConcat("-- Luau version " .. ctostring(LuauVersion) .. ", Types version " .. ctostring(TypesVersion))
	if Metadata.NativeInfo and Metadata.NativeInfo.FlagsAvailable then
		local NativeInfo2 = Metadata.NativeInfo
		PrintOrConcat(
			cstringformat(
				"-- Native flags: module --!native=%s, native function protos=%d, cold protos=%d (compiler metadata only)",
				ctostring(NativeInfo2.IsNativeModule),
				#NativeInfo2.NativeFunctionProtoIndices,
				#NativeInfo2.NativeColdProtoIndices
			)
		)
	else
		PrintOrConcat("-- Native flags: unavailable in this bytecode version")
	end
	PrintOrConcat("-- Time taken: " .. cstringformat("%.8fs", EndBenchmark))
	PrintOrConcat("")

	if
		ProtosCount == 0
		and DisassembledProtos
		and #DisassembledProtos > 0
		and DisassembledProtos[1].type == "source"
	then
		PrintOrConcat(DisassembledProtos[1].content)

		if ShoveIntoOneString then
			return ctableconcat(OutputParts, "\n")
		end

		return
	end

	if not DisassembledProtos then
		PrintOrConcat("Disassembly failed.")

		if ShoveIntoOneString then
			return ctableconcat(OutputParts, "\n")
		end

		return
	end

	local PrintedProtos = {}
	local function PrintProtoRecursive(ProtoData, Depth, IsMain, AllProtos)
		local TabSpace = cstringrep("    ", Depth)
		local RawProto = ProtoData.RawProto
		local CodeTable = RawProto.CodeTable
		local CodeTableLen = #CodeTable
		local KTable = RawProto.KTable
		local PTable = RawProto.PTable
		local ProtoLines = RawProto.InstructionLines
		local OpInfoMapV = OpInfoMaps[LuauVersion]
		local HandlersV = OpcodeHandlerMaps[LuauVersion]
		local InnerTabSpace = cstringrep("    ", Depth + (IsMain and 0 or 1))

		if not IsMain then
			local FuncName
			if
				RawProto.Source
				and RawProto.Source ~= "Invalid source index"
				and #RawProto.Source > 0
				and #RawProto.Source < 500
			then
				FuncName = RawProto.Source
			else
				FuncName = "anonymous_function_" .. ProtoData.ProtoIndex
			end

			local ParamNames = ctablecreate(ProtoData.NumParams)
			for Index = 1, ProtoData.NumParams do
				ParamNames[Index] = "var" .. (Index - 1)
			end

			if RawProto.Locals then
				local Locs = RawProto.Locals
				for Index = 1, #Locs do
					local L = Locs[Index]
					if L.StartPC == 0 and L.Register < ProtoData.NumParams then
						ParamNames[L.Register + 1] = L.Name
					end
				end
			end

			local Params = ctablecreate(ProtoData.NumParams + (ProtoData.IsVarArg and 1 or 0))
			for Index = 1, ProtoData.NumParams do
				Params[#Params + 1] = ParamNames[Index]
			end
			if ProtoData.IsVarArg then
				Params[#Params + 1] = "..."
			end

			local Sig = FuncName .. "(" .. ctableconcat(Params, ", ") .. ")"
			if ProtoData.LineDefined > 0 then
				Sig = Sig .. cstringformat(" -- Line %d", ProtoData.LineDefined)
			end
			local InfoCmt = cstringformat(
				"-- %d parameters, %d upvalues, %d constants, %d functions",
				RawProto.NumParams,
				RawProto.NumUpvalues,
				RawProto.SizeConsts,
				RawProto.SizeProtos
			)

			if not ShoveIntoOneString then
				print(TabSpace .. "")
				PrintOrConcat(TabSpace .. InfoCmt)
			else
				PrintOrConcat("\n" .. TabSpace .. InfoCmt)
			end
			PrintOrConcat(TabSpace .. "local function " .. Sig)
		end

		local JumpTargets = {}
		do
			local Pc = 1
			while Pc <= CodeTableLen do
				local Instr = CodeTable[Pc]
				local Op = OpInfoMapV[IsFromRoblox and cbit32band(Instr, 0xFF) or cbit32band(Instr * 227, 0xFF)]
				if Op then
					if Op.Type:find("sBx") then
						local Bx = cbit32rshift(Instr, 16)
						local SBx = Bx >= 0x8000 and Bx - 0x10000 or Bx
						local Tgt = Pc + 1 + SBx
						JumpTargets[Tgt] = (JumpTargets[Tgt] or "") .. "::" .. Pc .. "::, "
					elseif Op.Name == "JUMPBACK" then
						local Tgt = Pc + 1 - cbit32rshift(Instr, 16)
						JumpTargets[Tgt] = (JumpTargets[Tgt] or "") .. "::" .. Pc .. "::, "
					end
					if Op.Aux then
						Pc = Pc + 1
					end
				end
				Pc = Pc + 1
			end
		end

		local IArgs = {
			Proto = RawProto,
			KTable = KTable,
			StringTable = StringTable,
			AllProtos = AllProtos,
		}

		local UpvalueCounter = 0
		local CurrentPc = 1

		while CurrentPc <= CodeTableLen do
			if JumpTargets[CurrentPc] then
				PrintOrConcat(InnerTabSpace .. JumpTargets[CurrentPc]:sub(1, -3))
			end

			local Instruction = CodeTable[CurrentPc]
			local OpcodeNum = IsFromRoblox and cbit32band(Instruction, 0xFF) or cbit32band(Instruction * 227, 0xFF)
			local OpInfo = OpInfoMapV[OpcodeNum]
			local Opname = OpInfo and OpInfo.Name or "UNKNOWN"

			local RegA = cbit32band(cbit32rshift(Instruction, 8), 0xFF)
			local Bx = cbit32rshift(Instruction, 16)
			local RegB = cbit32band(Bx, 0xFF)
			local Compiler = cbit32band(cbit32rshift(Instruction, 24), 0xFF)
			local SBx = Bx >= 0x8000 and Bx - 0x10000 or Bx

			if Opname == "NEWCLOSURE" then
				local ChildProtoData = ProtoData.Protos[Bx + 1]
				if ChildProtoData and not PrintedProtos[ChildProtoData.ProtoIndex] then
					PrintedProtos[ChildProtoData.ProtoIndex] = true
					PrintProtoRecursive(ChildProtoData, Depth + (IsMain and 0 or 1), false, AllProtos)
				end
			elseif Opname == "DUPCLOSURE" then
				local Constant = KTable[Bx + 1]
				local Pi = Constant and Constant.Value
				local Tpd = Pi and AllProtos[Pi + 1]
				if Tpd and not PrintedProtos[Pi] then
					PrintedProtos[Pi] = true
					PrintProtoRecursive(Tpd, Depth + (IsMain and 0 or 1), false, AllProtos)
				end
			end

			IArgs.A = RegA
			IArgs.B = RegB
			IArgs.C = Compiler
			IArgs.Bx = Bx
			IArgs.SBx = SBx
			IArgs.SAx = cbit32rshift(Instruction, 8)
			IArgs.CodeIndex = CurrentPc - 1
			IArgs.Aux = nil
			IArgs.UpvalIndex = nil
			IArgs.ChildProto = nil

			if Opname == "NEWCLOSURE" then
				IArgs.ChildProto = PTable[Bx + 1]
			end

			local InstrPc = CurrentPc
			if OpInfo and OpInfo.Aux then
				CurrentPc = CurrentPc + 1
				IArgs.Aux = CodeTable[CurrentPc]
			end

			local Handler = HandlersV[Opname]
			local OperandsStr, CommentStr = "", ""
			if Handler then
				if Opname == "CAPTURE" then
					IArgs.UpvalIndex = UpvalueCounter
					UpvalueCounter = UpvalueCounter + 1
				end
				OperandsStr, CommentStr = Handler(IArgs)
			else
				CommentStr = "Unimplemented Opcode: " .. Opname
			end

			local OpAndOperands = (OperandsStr and OperandsStr ~= "") and (Opname .. " " .. ctostring(OperandsStr))
				or Opname
			local LineNumber = ProtoLines and ProtoLines[InstrPc] or "?"
			PrintOrConcat(
				cstringformat(
					"%s[Line %s] [%d] [0x%08X]        %-40s; %s",
					InnerTabSpace,
					ctostring(LineNumber),
					InstrPc - 1,
					Instruction,
					OpAndOperands,
					CommentStr
				)
			)

			CurrentPc = CurrentPc + 1
		end

		if not IsMain then
			if not ShoveIntoOneString then
				PrintOrConcat(TabSpace .. "end")
				print(TabSpace .. "")
			else
				PrintOrConcat(TabSpace .. "end\n")
			end
		end
	end

	local MainProto
	local LastProtoIndex = #DisassembledProtos

	for Index = 1, #DisassembledProtos do
		local Proto = DisassembledProtos[Index]

		if Proto.ProtoIndex == LastProtoIndex - 1 then
			MainProto = Proto

			break
		end
	end

	if MainProto then
		PrintProtoRecursive(MainProto, 0, true, DisassembledProtos)
	end

	PrintOrConcat(cstringformat("[END OF DISASSEMBLY]"))

	if ShoveIntoOneString then
		return ctableconcat(OutputParts, "\n")
	end

	return nil
end

return {
	DisassembleCore = DisassembleCore,
}
end)()

modules["Assembler"] = (function()
local Constants = modules["Constants"]
local Disassembler = modules["Disassembler"]
local Opcodes = modules["Opcodes"]

local LbcConstantBoolean = Constants.LbcConstantBoolean
local LbcConstantClassShape = Constants.LbcConstantClassShape
local LbcConstantClosure = Constants.LbcConstantClosure
local LbcConstantImport = Constants.LbcConstantImport
local LbcConstantInteger = Constants.LbcConstantInteger
local LbcConstantNumber = Constants.LbcConstantNumber
local LbcConstantString = Constants.LbcConstantString
local LbcConstantTable = Constants.LbcConstantTable
local LbcConstantTableWithConstants = Constants.LbcConstantTableWithConstants
local LbcConstantVector = Constants.LbcConstantVector
local LbcConstantVectorDouble = Constants.LbcConstantVectorDouble
local LbcVersionClasses = Constants.LbcVersionClasses
local LbcVersionMin = Constants.LbcVersionMin
local OpTableVersionMap = Opcodes.OpTableVersionMap

local function ReadVarIntStr(Str, Offset)
	local Result, Shift = 0, 0
	while true do
		local Byte = cstringbyte(Str, Offset)
		Offset = Offset + 1
		Result = cbit32bor(Result, cbit32lshift(cbit32band(Byte, 0x7F), Shift))
		if cbit32band(Byte, 0x80) == 0 then
			break
		end
		Shift = Shift + 7
	end
	return Result, Offset
end

local function TransformBytecodeOpcodes(Bytecode, IsEncoding)
	local Src = cbufferfromstring(Bytecode)
	local SrcLen = cbufferlen(Src)
	local Out = cbuffercreate(SrcLen)
	cbuffercopy(Out, 0, Src, 0, SrcLen)

	local Mult = IsEncoding and 227 or 203

	local Str = Bytecode
	local Offset = 1

	local function NextU8()
		local Value = cstringbyte(Str, Offset)
		Offset = Offset + 1
		return Value
	end

	local function SkipN(Count)
		Offset = Offset + Count
	end

	local function NextVarInt()
		local Value
		Value, Offset = ReadVarIntStr(Str, Offset)
		return Value
	end

	local Version = NextU8()
	if not ((Version >= LbcVersionMin and Version <= Constants.LbcVersionMax) or Version == LbcVersionClasses) then
		error(cstringformat("TransformBytecodeOpcodes: unsupported bytecode version %d", Version))
	end

	local AuxMap = {}
	local VersionOpTable = OpTableVersionMap[Version]
	for _, Op in cipairs(VersionOpTable) do
		if Op.Aux then
			AuxMap[(Op.Number * 203) % 256] = true
		end
	end

	local TypesVersion = 0
	if Version >= 4 then
		TypesVersion = NextU8()
	end

	local NStrings = NextVarInt()
	for _ = 1, NStrings do
		local Slen = NextVarInt()
		if Slen > 0 then
			SkipN(Slen)
		end
	end

	if TypesVersion == 3 then
		while NextU8() ~= 0 do
		end
	end

	local NProtos = NextVarInt()

	for _ = 1, NProtos do
		local ProtoEndOffset
		if Version >= 12 then
			local ProtoSize = NextVarInt()
			ProtoEndOffset = Offset + ProtoSize
		end

		if Version >= 4 then
			SkipN(5)
			local TypeInfoSize = NextVarInt()
			SkipN(TypeInfoSize)
		else
			SkipN(4)
		end

		local SizeCode = NextVarInt()

		local CodeStartBuf = Offset - 1

		local SkipNextAsAux = false

		for Index = 0, SizeCode - 1 do
			local WBufOff = CodeStartBuf + Index * 4
			local Instr = cbufferreadu32(Out, WBufOff)

			if SkipNextAsAux then
				SkipNextAsAux = false
			else
				local RawOp = cbit32band(Instr, 0xFF)

				local SeqOp
				if IsEncoding then
					SeqOp = RawOp
				else
					SeqOp = (RawOp * 203) % 256
				end

				local NewOp = (RawOp * Mult) % 256
				local NewInstr = cbit32bor(cbit32band(Instr, 0xFFFFFF00), NewOp)
				cbufferwriteu32(Out, WBufOff, NewInstr)

				if AuxMap[SeqOp] then
					SkipNextAsAux = true
				end
			end
		end

		SkipN(SizeCode * 4)

		local SizeConsts = NextVarInt()

		local SkipConstant
		SkipConstant = function()
			local KType = NextU8()
			if KType == LbcConstantBoolean then
				SkipN(1)
			elseif KType == LbcConstantNumber then
				SkipN(8)
			elseif KType == LbcConstantString then
				NextVarInt()
			elseif KType == LbcConstantImport then
				SkipN(4)
			elseif KType == LbcConstantTable then
				local Sz = NextVarInt()
				for _ = 1, Sz do
					NextVarInt()
				end
			elseif KType == LbcConstantClosure then
				NextVarInt()
			elseif KType == LbcConstantVector then
				SkipN(16)
			elseif KType == LbcConstantTableWithConstants then
				local Sz = NextVarInt()
				for _ = 1, Sz do
					NextVarInt()
					SkipN(4)
				end
			elseif KType == LbcConstantInteger then
				SkipN(1)
				while cbit32band(NextU8(), 0x80) ~= 0 do
				end
			elseif KType == LbcConstantClassShape then
				NextVarInt()
				local PrivateFields = NextU8()
				local PrivateMethods = NextU8()
				local Properties = NextVarInt()
				local Methods = NextVarInt()
				for _ = 1, Properties - PrivateFields + Methods - PrivateMethods do
					NextVarInt()
				end
			elseif KType == LbcConstantVectorDouble then
				SkipN(32)
			end
		end

		for _ = 1, SizeConsts do
			SkipConstant()
		end

		local SizeProtoRefs = NextVarInt()
		for _ = 1, SizeProtoRefs do
			NextVarInt()
		end

		NextVarInt()
		NextVarInt()

		if NextU8() == 1 then
			local CompKey = NextU8()
			local LineInterval = 2 ^ CompKey
			SkipN(SizeCode)
			local Intervals = cmathfloor((SizeCode - 1) / LineInterval) + 1
			SkipN(Intervals * 4)
		end

		if NextU8() == 1 then
			local NLocals = NextVarInt()
			for _ = 1, NLocals do
				NextVarInt()
				NextVarInt()
				NextVarInt()
				NextU8()
			end
			local NUpvals = NextVarInt()
			for _ = 1, NUpvals do
				NextVarInt()
			end
		end

		if Version >= 11 then
			local FeedbackSize = NextVarInt()
			for _ = 1, FeedbackSize do
				NextU8()
				NextVarInt()
			end
		end

		if ProtoEndOffset then
			if Offset > ProtoEndOffset then
				error("TransformBytecodeOpcodes: proto data exceeds its size prefix")
			end
			Offset = ProtoEndOffset
		end
	end

	return cbuffertostring(Out)
end

function Disassembler.Assemble(LuauBytecode)
	assert(ctype(LuauBytecode) == "string", "Disassembler.Assemble: expected string, got " .. ctype(LuauBytecode))

	if cstringbyte(LuauBytecode, 1) == 0 then
		return LuauBytecode
	end

	local Ok, Result = pcall(TransformBytecodeOpcodes, LuauBytecode, true)
	if not Ok then
		error("Disassembler.Assemble failed: " .. ctostring(Result))
	end
	return Result
end

function Disassembler.Decode(MachineBytecode)
	assert(ctype(MachineBytecode) == "string", "Disassembler.Decode: expected string, got " .. ctype(MachineBytecode))

	if cstringbyte(MachineBytecode, 1) == 0 then
		return MachineBytecode
	end

	local Ok, Result = pcall(TransformBytecodeOpcodes, MachineBytecode, false)
	if not Ok then
		error("Disassembler.Decode failed: " .. ctostring(Result))
	end
	return Result
end

function Disassembler.CompileLuau(Source, Options)
	assert(ctype(Source) == "string", "Disassembler.CompileLuau: expected string, got " .. ctype(Source))
	local Bytecode = Disassembler.Compiler.Compile(Source, Options)
	if cstringbyte(Bytecode, 1) == 0 then
		error("Disassembler.CompileLuau: " .. cstringsub(Bytecode, 2), 0)
	end
	return Bytecode
end

return true
end)()

modules["Lexer"] = (function()
local Lexer = {}
Lexer.__index = Lexer
local Keywords = {}

for Word in
	("and break do else elseif end false for function if in local nil not or repeat return then true until while"):gmatch(
		"%a+"
	)
do
	Keywords[Word] = true
end

local function Fail(Line, Msg)
	error(cstringformat(":%d: %s", Line, Msg), 0)
end

function Lexer.New(Src)
	local self = setmetatable({}, Lexer)
	self.src = Src
	self.pos = 1
	self.line = 1
	self.braceStack = {}
	self.hotcomments = {}
	self.sawCode = false
	self.queue = {}
	return self
end

function Lexer:Newline(Pos)
	local Item = cstringbyte(self.src, Pos)
	if Item == 13 and cstringbyte(self.src, Pos + 1) == 10 then
		self.line += 1
		return Pos + 2
	end
	self.line += 1
	return Pos + 1
end

function Lexer:SkipLongBracket(Pos)
	local Src = self.src
	local Lvl = 0
	local Tail = Pos + 1
	while cstringbyte(Src, Tail) == 61 do
		Lvl += 1
		Tail += 1
	end
	if cstringbyte(Src, Tail) ~= 91 then
		return nil
	end
	return Lvl, Tail + 1
end

function Lexer:ReadLongString(Pos, Lvl, StartLine)
	local Src = self.src
	local Close = "]" .. cstringrep("=", Lvl) .. "]"
	local Item = cstringbyte(Src, Pos)
	if Item == 13 then
		Pos = self:Newline(Pos)
	elseif Item == 10 then
		Pos = self:Newline(Pos)
	end
	local Out = {}
	while true do
		local Expr = cstringfind(Src, Close, Pos, true)
		local Nl = cstringfind(Src, "[\r\n]", Pos)
		if not Expr then
			Fail(StartLine, "unfinished long string")
		end
		if Nl and Nl < Expr then
			Out[#Out + 1] = cstringsub(Src, Pos, Nl - 1)
			local Np = self:Newline(Nl)
			Out[#Out + 1] = "\n"
			Pos = Np
		else
			Out[#Out + 1] = cstringsub(Src, Pos, Expr - 1)
			return ctableconcat(Out), Expr + #Close
		end
	end
end

local Esc = {
	n = "\n",
	t = "\t",
	r = "\r",
	a = "\a",
	b = "\b",
	f = "\f",
	v = "\v",
	["\\"] = "\\",
	['"'] = '"',
	["'"] = "'",
	["`"] = "`",
	["{"] = "{",
}

function Lexer:ReadQuoted(Pos, Quote, Interp)
	local Src = self.src
	local StartLine = self.line
	local Out = {}
	while true do
		local Item = cstringbyte(Src, Pos)
		if not Item then
			Fail(StartLine, "unfinished string")
		end
		if Interp then
			if Item == 96 then
				return ctableconcat(Out), Pos + 1, "end"
			elseif Item == 123 then
				if cstringbyte(Src, Pos + 1) == 123 then
					Fail(self.line, "double braces are not permitted within interpolated strings; did you mean '\\{'?")
				end
				return ctableconcat(Out), Pos + 1, "expr"
			end
		elseif Item == Quote then
			return ctableconcat(Out), Pos + 1
		end
		if Item == 10 or Item == 13 then
			if Interp then
				Out[#Out + 1] = "\n"
				Pos = self:Newline(Pos)
			else
				Fail(StartLine, "unfinished string")
			end
		elseif Item == 92 then
			local Count = cstringsub(Src, Pos + 1, Pos + 1)
			if Count == "x" then
				local Hash = cstringsub(Src, Pos + 2, Pos + 3)
				if not Hash:match("^%x%x$") then
					Fail(self.line, "hexadecimal escape sequence must have two hex digits")
				end
				Out[#Out + 1] = cstringchar(tonumber(Hash, 16))
				Pos += 4
			elseif Count == "z" then
				Pos += 2
				while true do
					local Word = cstringbyte(Src, Pos)
					if Word == 10 or Word == 13 then
						Pos = self:Newline(Pos)
					elseif Word == 32 or Word == 9 or Word == 11 or Word == 12 then
						Pos += 1
					else
						break
					end
				end
			elseif Count == "u" then
				local Hash, Expr = Src:match("^{(%x+)}()", Pos + 2)
				if not Hash then
					Fail(self.line, "unicode escape must be of the form \\u{XXX}")
				end
				local Cp = tonumber(Hash, 16)
				if Cp > 0x10FFFF then
					Fail(self.line, "unicode codepoint too large")
				end
				Out[#Out + 1] = utf8.char(Cp)
				Pos = Expr
			elseif Count == "\r" or Count == "\n" then
				Out[#Out + 1] = "\n"
				Pos = self:Newline(Pos + 1)
			elseif Count:match("%d") then
				local Data = Src:match("^%d%d?%d?", Pos + 1)
				local Value = tonumber(Data)
				if Value > 255 then
					Fail(self.line, "decimal escape too large")
				end
				Out[#Out + 1] = cstringchar(Value)
				Pos += 1 + #Data
			elseif Esc[Count] then
				Out[#Out + 1] = Esc[Count]
				Pos += 2
			elseif Interp then
				Out[#Out + 1] = Count
				Pos += 2
			else
				Fail(self.line, "invalid escape sequence '\\" .. Count .. "'")
			end
		else
			local Stop = Pos
			while true do
				local Data = cstringbyte(Src, Stop)
				if
					not Data
					or Data == 92
					or Data == 10
					or Data == 13
					or (Interp and (Data == 96 or Data == 123))
					or (not Interp and Data == Quote)
				then
					break
				end
				Stop += 1
			end
			if Stop == Pos then
				Stop = Pos + 1
			end
			Out[#Out + 1] = cstringsub(Src, Pos, Stop - 1)
			Pos = Stop
		end
	end
end

local function ParseInteger(Str, Line)
	local Base, Digits = 10, Str
	if Str:match("^0[xX]") then
		Base, Digits = 16, Str:sub(3)
	elseif Str:match("^0[bB]") then
		Base, Digits = 2, Str:sub(3)
	end
	if Digits == "" then
		Fail(Line, "malformed number")
	end
	local Hi, Lo = 0, 0
	for Ch in Digits:gmatch(".") do
		local Data = tonumber(Ch, Base)
		if not Data then
			Fail(Line, "malformed number")
		end
		local Node = Lo * Base + Data
		Lo = Node % 4294967296
		Hi = (Hi * Base + cmathfloor(Node / 4294967296)) % 4294967296
	end
	return { hi = Hi, lo = Lo }
end

local function ParseNumber(Text, Line)
	local Str = Text:gsub("_", "")
	if Str:sub(-1) == "i" and #Str > 1 then
		return ParseInteger(Str:sub(1, -2), Line), true
	end
	local Value
	if Str:match("^0[xX]") then
		if Str:match("^0[xX]%x+$") then
			Value = 0
			for Data in Str:sub(3):gmatch(".") do
				Value = Value * 16 + tonumber(Data, 16)
			end
		else
			Value = tonumber(Str)
		end
	elseif Str:match("^0[bB]") then
		if Str:match("^0[bB][01]+$") then
			Value = 0
			for Data in Str:sub(3):gmatch(".") do
				Value = Value * 2 + tonumber(Data)
			end
		end
	else
		if Str:match("^[%d%.]+[eE]?[%+%-]?%d*$") or Str:match("^%.?%d") then
			Value = tonumber(Str)
		end
	end
	if Value == nil then
		Fail(Line, "malformed number")
	end
	return Value
end

local Ops3 = { ["..."] = true, ["//="] = true, ["..="] = true }

local Ops2 = {
	["=="] = true,
	["~="] = true,
	["<="] = true,
	[">="] = true,
	[".."] = true,
	["+="] = true,
	["-="] = true,
	["*="] = true,
	["/="] = true,
	["%="] = true,
	["^="] = true,
	["//"] = true,
	["->"] = true,
	["::"] = true,
}

function Lexer:LexRaw0()
	local Src = self.src
	local Pos = self.pos
	while true do
		local Item = cstringbyte(Src, Pos)
		if Item == 10 or Item == 13 then
			Pos = self:Newline(Pos)
		elseif Item == 32 or Item == 9 or Item == 11 or Item == 12 then
			Pos += 1
		elseif Item == 45 and cstringbyte(Src, Pos + 1) == 45 then
			local StartLine = self.line
			local Tail = Pos + 2
			local Lvl, After
			if cstringbyte(Src, Tail) == 91 then
				Lvl, After = self:SkipLongBracket(Tail)
			end
			if Lvl then
				local _, Np = self:ReadLongString(After, Lvl, StartLine)
				Pos = Np
			else
				local Expr = cstringfind(Src, "[\r\n]", Tail) or #Src + 1
				if not self.sawCode and cstringbyte(Src, Tail) == 33 then
					self.hotcomments[#self.hotcomments + 1] = cstringsub(Src, Tail + 1, Expr - 1):match("^%s*(.-)%s*$")
				end
				Pos = Expr
			end
		else
			break
		end
	end
	local Line = self.line
	self.tokStart = Pos
	local Item = cstringbyte(Src, Pos)
	if not Item then
		self.pos = Pos
		return { t = "eof", line = Line, eline = Line }
	end
	self.sawCode = true
	local Tok
	if (Item >= 65 and Item <= 90) or (Item >= 97 and Item <= 122) or Item == 95 then
		local Expr = cselect(2, cstringfind(Src, "^[%w_]+", Pos))
		local Word = cstringsub(Src, Pos, Expr)
		self.pos = Expr + 1
		if Keywords[Word] then
			return { t = Word, v = Word, line = Line, eline = Line }
		end
		return { t = "name", v = Word, line = Line, eline = Line }
	elseif
		(Item >= 48 and Item <= 57)
		or (Item == 46 and (cstringbyte(Src, Pos + 1) or 0) >= 48 and (cstringbyte(Src, Pos + 1) or 0) <= 57)
	then
		local Tail = Pos
		while true do
			local Data = cstringbyte(Src, Tail)
			if not Data then
				break
			end
			if
				(Data >= 48 and Data <= 57)
				or (Data >= 65 and Data <= 90)
				or (Data >= 97 and Data <= 122)
				or Data == 46
				or Data == 95
			then
				local IsHex = cstringsub(Src, Pos, Pos + 1):match("^0[xX]") ~= nil
				if (not IsHex and (Data == 101 or Data == 69)) or (IsHex and (Data == 112 or Data == 80)) then
					local Count = cstringbyte(Src, Tail + 1)
					if Count == 43 or Count == 45 then
						Tail += 1
					end
				end
				Tail += 1
			else
				break
			end
		end
		local Text = cstringsub(Src, Pos, Tail - 1)
		self.pos = Tail
		local Value, IsInt = ParseNumber(Text, Line)
		return { t = IsInt and "integer" or "number", v = Value, line = Line, eline = Line }
	elseif Item == 34 or Item == 39 then
		local Str, Np = self:ReadQuoted(Pos + 1, Item, false)
		self.pos = Np
		return { t = "string", v = Str, line = Line, eline = self.line }
	elseif Item == 96 then
		local Str, Np, Kind = self:ReadQuoted(Pos + 1, 96, true)
		self.pos = Np
		if Kind == "end" then
			return { t = "interpsimple", v = Str, line = Line, eline = self.line }
		end
		self.braceStack[#self.braceStack + 1] = "interp"
		return { t = "interpbegin", v = Str, line = Line, eline = self.line }
	elseif Item == 91 then
		local Lvl, After = self:SkipLongBracket(Pos)
		if Lvl then
			local Str, Np = self:ReadLongString(After, Lvl, Line)
			self.pos = Np
			return { t = "string", v = Str, line = Line, eline = self.line }
		end
	elseif Item == 123 then
		self.braceStack[#self.braceStack + 1] = "normal"
		self.pos = Pos + 1
		return { t = "{", line = Line, eline = Line }
	elseif Item == 125 then
		local Top = self.braceStack[#self.braceStack]
		if Top == "interp" then
			self.braceStack[#self.braceStack] = nil
			local Str, Np, Kind = self:ReadQuoted(Pos + 1, 96, true)
			self.pos = Np
			if Kind == "end" then
				return { t = "interpend", v = Str, line = Line, eline = self.line }
			end
			self.braceStack[#self.braceStack + 1] = "interp"
			return { t = "interpmid", v = Str, line = Line, eline = self.line }
		end
		if Top then
			self.braceStack[#self.braceStack] = nil
		end
		self.pos = Pos + 1
		return { t = "}", line = Line, eline = Line }
	end
	local S3, S2 = cstringsub(Src, Pos, Pos + 2), cstringsub(Src, Pos, Pos + 1)
	if Ops3[S3] then
		self.pos = Pos + 3
		return { t = S3, line = Line, eline = Line }
	elseif Ops2[S2] then
		self.pos = Pos + 2
		return { t = S2, line = Line, eline = Line }
	end
	local S1 = cstringsub(Src, Pos, Pos)
	if cstringfind("+-*/%^#<>=(),;:.[]@?|&~", S1, 1, true) then
		self.pos = Pos + 1
		return { t = S1, line = Line, eline = Line }
	end
	Fail(Line, "unexpected character '" .. S1 .. "'")
end

function Lexer:LexRaw()
	local Tok = self:LexRaw0()
	Tok.p0, Tok.p1 = self.tokStart, self.pos
	return Tok
end

function Lexer:Next()
	local Tail = self.queue
	if #Tail > 0 then
		return ctableremove(Tail, 1)
	end
	return self:LexRaw()
end

function Lexer:Peek(Count)
	local Tail = self.queue
	while #Tail < Count do
		Tail[#Tail + 1] = self:LexRaw()
	end
	return Tail[Count]
end

return Lexer
end)()

modules["Parser"] = (function()
local Parser = {}
Parser.__index = Parser

local function Fail2(Line, Msg)
	error(cstringformat(":%d: %s", Line, Msg), 0)
end

local Binpri = {
	["+"] = { 6, 6, "Add" },
	["-"] = { 6, 6, "Sub" },
	["*"] = { 7, 7, "Mul" },
	["/"] = { 7, 7, "Div" },
	["//"] = { 7, 7, "FloorDiv" },
	["%"] = { 7, 7, "Mod" },
	["^"] = { 10, 9, "Pow" },
	[".."] = { 5, 4, "Concat" },
	["~="] = { 3, 3, "CompareNe" },
	["=="] = { 3, 3, "CompareEq" },
	["<"] = { 3, 3, "CompareLt" },
	["<="] = { 3, 3, "CompareLe" },
	[">"] = { 3, 3, "CompareGt" },
	[">="] = { 3, 3, "CompareGe" },
	["and"] = { 2, 2, "And" },
	["or"] = { 1, 1, "Or" },
}

local Unops = { ["not"] = "Not", ["-"] = "Minus", ["#"] = "Len" }

local Compound = {
	["+="] = "Add",
	["-="] = "Sub",
	["*="] = "Mul",
	["/="] = "Div",
	["//="] = "FloorDiv",
	["%="] = "Mod",
	["^="] = "Pow",
	["..="] = "Concat",
}

local BlockEnd = { eof = true, ["end"] = true, ["else"] = true, ["elseif"] = true, ["until"] = true }

function Parser.New(Lexer2)
	local self = setmetatable({}, Parser)
	self.lx = Lexer2
	self.cur = Lexer2:Next()
	self.prevLine = 1
	self.functionStack = {}
	self.localMap = {}
	self.localStack = {}
	return self
end

function Parser:Advance()
	local Tag = self.cur
	self.prevLine = Tag.eline
	self.cur = self.lx:Next()
	return Tag
end

function Parser:Peek(Count)
	return self.lx:Peek(Count)
end

local function Describe(Tag)
	if Tag.t == "eof" then
		return "<eof>"
	elseif Tag.t == "name" or Tag.t == "number" then
		return ctostring(Tag.v)
	elseif Tag.t == "string" then
		return "string"
	end
	return "'" .. Tag.t .. "'"
end

function Parser:Expect(Tt, Ctx)
	local Tag = self.cur
	if Tag.t ~= Tt then
		Fail2(Tag.line, cstringformat("Expected '%s' when parsing %s, got %s", Tt, Ctx or "expression", Describe(Tag)))
	end
	return self:Advance()
end

function Parser:ExpectMatch(Tt, Open, OpenLine)
	local Tag = self.cur
	if Tag.t ~= Tt then
		local Extra = ""
		if OpenLine ~= Tag.line then
			Extra = cstringformat(" (to close '%s' at line %d)", Open, OpenLine)
		end
		Fail2(Tag.line, cstringformat("Expected '%s'%s, got %s", Tt, Extra, Describe(Tag)))
	end
	return self:Advance()
end

function Parser:Accept(Tt)
	if self.cur.t == Tt then
		return self:Advance()
	end
	return nil
end

function Parser:ExpectName(Ctx)
	local Tag = self.cur
	if Tag.t ~= "name" then
		Fail2(Tag.line, cstringformat("Expected identifier when parsing %s, got %s", Ctx, Describe(Tag)))
	end
	self:Advance()
	return Tag
end

function Parser:CurFunction()
	return self.functionStack[#self.functionStack]
end

function Parser:PushLocal(Name, Line)
	local Func = self:CurFunction()
	local Local = {
		name = Name,
		shadow = self.localMap[Name],
		functionDepth = #self.functionStack - 1,
		loopDepth = Func.loopDepth,
		line = Line,
	}
	self.localMap[Name] = Local
	self.localStack[#self.localStack + 1] = Local
	return Local
end

function Parser:SaveLocals()
	return #self.localStack
end

function Parser:RestoreLocals(Count)
	local St = self.localStack
	for Index = #St, Count + 1, -1 do
		local Local = St[Index]
		self.localMap[Local.name] = Local.shadow
		St[Index] = nil
	end
end

function Parser:ResolveName(Tok)
	local Local = self.localMap[Tok.v]
	if Local then
		return {
			k = "Local",
			["local"] = Local,
			upvalue = Local.functionDepth ~= #self.functionStack - 1,
			line = Tok.line,
			eline = Tok.eline,
			name = Tok.v,
			epos = Tok.p1,
		}
	end
	return { k = "Global", name = Tok.v, line = Tok.line, eline = Tok.eline }
end

function Parser:ParseBlock()
	local First = self.cur
	local Saved = self:SaveLocals()
	local Body = self:ParseStatements()
	self:RestoreLocals(Saved)
	return { k = "Block", body = Body, line = First.line, eline = self.prevLine }
end

function Parser:ParseStatements()
	local Body = {}
	while not BlockEnd[self.cur.t] do
		local IsLast = self.cur.t == "return"
		local StartTok = self.cur
		local St = self:ParseStat()
		St.spos = StartTok.p0
		Body[#Body + 1] = St
		self:Accept(";")
		if IsLast then
			break
		end
	end
	return Body
end

function Parser:ParseStat()
	local Tag = self.cur
	local Tt = Tag.t
	if Tt == "if" then
		return self:ParseIf()
	elseif Tt == "while" then
		return self:ParseWhile()
	elseif Tt == "do" then
		self:Advance()
		local Body = self:ParseBlock()
		local Expr = self:ExpectMatch("end", "do", Tag.line)
		Body.line = Tag.line
		Body.eline = Expr.eline
		return Body
	elseif Tt == "for" then
		return self:ParseFor()
	elseif Tt == "repeat" then
		return self:ParseRepeat()
	elseif Tt == "function" then
		return self:ParseFunctionStat(false)
	elseif Tt == "local" then
		return self:ParseLocal(Tag)
	elseif Tt == "return" then
		return self:ParseReturn()
	elseif Tt == "break" then
		self:Advance()
		if self:CurFunction().loopDepth == 0 then
			Fail2(Tag.line, "break statement must be inside a loop")
		end
		return { k = "Break", line = Tag.line, eline = Tag.eline }
	elseif Tt == "@" then
		return self:ParseAttributedStat()
	end
	local Entry = self:ParsePrimaryExpr(true)
	if Entry.k == "Call" then
		return { k = "ExprStat", expr = Entry, line = Entry.line, eline = Entry.eline }
	end
	local Item = self.cur.t
	if Item == "," or Item == "=" then
		return self:ParseAssignment(Entry)
	end
	if Compound[Item] then
		self:Advance()
		local Value = self:ParseExpr()
		return {
			k = "CompoundAssign",
			op = Compound[Item],
			var = Entry,
			value = Value,
			line = Entry.line,
			eline = Value.eline,
		}
	end
	local Ident = (Entry.k == "Global" or Entry.k == "Local") and Entry.name
	if Ident == "type" then
		return self:ParseTypeAlias(Entry.line)
	elseif Ident == "export" and self.cur.t == "name" and self.cur.v == "type" then
		self:Advance()
		return self:ParseTypeAlias(Entry.line)
	elseif Ident == "continue" then
		if self:CurFunction().loopDepth == 0 then
			Fail2(Entry.line, "continue statement must be inside a loop")
		end
		return { k = "Continue", line = Entry.line, eline = Entry.eline }
	elseif Ident == "const" then
		return self:ParseLocal(Tag, true)
	end
	Fail2(Tag.line, "Incomplete statement: expected assignment or a function call")
end

function Parser:ParseAttributes()
	local Native = false
	while self.cur.t == "@" do
		self:Advance()
		if self.cur.t == "[" then
			local Depth = 0
			repeat
				if self.cur.t == "[" then
					Depth += 1
				elseif self.cur.t == "]" then
					Depth -= 1
				elseif self.cur.t == "name" and self.cur.v == "native" then
					Native = true
				elseif self.cur.t == "eof" then
					Fail2(self.cur.line, "unterminated attribute list")
				end
				self:Advance()
			until Depth == 0
		else
			local Count = self:ExpectName("attribute name")
			if Count.v == "native" then
				Native = true
			end
		end
	end
	return Native
end

function Parser:ParseAttributedStat()
	local Start = self.cur
	local Native = self:ParseAttributes()
	if self.cur.t == "function" then
		local Node = self:ParseFunctionStat(Native, Start)
		Node.func.line = Start.line
		return Node
	elseif self.cur.t == "local" then
		local Lt = self:Advance()
		if self.cur.t ~= "function" then
			Fail2(self.cur.line, "Expected 'function' after attributes on local")
		end
		local Node = self:ParseLocalFunction(Lt, Native)
		Node.func.line = Start.line
		return Node
	end
	Fail2(self.cur.line, "Expected 'function' or 'local function' after attribute")
end

function Parser:ParseIfHead()
	local Item = self.cur
	if Item.t == "local" or (Item.t == "name" and Item.v == "const" and self:Peek(1).t == "name") then
		self:Advance()
		local Nt = self:ExpectName("variable name")
		if self.cur.t == ":" then
			self:Advance()
			self:ParseType()
		end
		if self.cur.t == "," then
			Fail2(
				self.cur.line,
				"Expected '=' after variable name in 'if local', got ','; only a single binding is allowed"
			)
		end
		self:Expect("=", "if local declaration")
		local Cond = self:ParseExpr()
		return Cond, Nt
	end
	return self:ParseExpr(), nil
end

function Parser:ParseIf()
	local Start = self:Advance()
	local Cond, Bind = self:ParseIfHead()
	self:Expect("then", "if statement")
	local Saved = self:SaveLocals()
	local Lv = Bind and self:PushLocal(Bind.v, Bind.line)
	local Thenbody = self:ParseBlock()
	self:RestoreLocals(Saved)
	local Node = { k = "If", condition = Cond, conditionLocal = Lv or nil, thenbody = Thenbody, line = Start.line }
	local Tag = self.cur
	if Tag.t == "elseif" then
		Node.elsebody = self:ParseIf()
		Node.eline = Node.elsebody.eline
		return Node
	end
	if Tag.t == "else" then
		self:Advance()
		Node.elsebody = self:ParseBlock()
		Node.thenEnd = Tag.line
	end
	local Expr = self:ExpectMatch("end", "if", Start.line)
	Node.eline = Expr.eline
	return Node
end

function Parser:ParseLoopBody()
	local Func = self:CurFunction()
	Func.loopDepth += 1
	local Body = self:ParseBlock()
	Func.loopDepth -= 1
	return Body
end

function Parser:ParseWhile()
	local Start = self:Advance()
	local Cond = self:ParseExpr()
	self:Expect("do", "while loop")
	local Body = self:ParseLoopBody()
	local Expr = self:ExpectMatch("end", "while", Start.line)
	return { k = "While", condition = Cond, body = Body, line = Start.line, eline = Expr.eline }
end

function Parser:ParseRepeat()
	local Start = self:Advance()
	local Func = self:CurFunction()
	Func.loopDepth += 1
	local Saved = self:SaveLocals()
	local First = self.cur
	local Stats = self:ParseStatements()
	local Body = { k = "Block", body = Stats, line = First.line, eline = self.prevLine }
	self:ExpectMatch("until", "repeat", Start.line)
	local Cond = self:ParseExpr()
	self:RestoreLocals(Saved)
	Func.loopDepth -= 1
	return { k = "Repeat", body = Body, condition = Cond, line = Start.line, eline = Cond.eline }
end

function Parser:ParseFor()
	local Start = self:Advance()
	local N1 = self:ExpectName("for loop")
	if self.cur.t == "=" then
		if self.cur.t == "=" then
			self:Advance()
		end
		local From = self:ParseExpr()
		self:Expect(",", "for loop")
		local To = self:ParseExpr()
		local Step
		if self:Accept(",") then
			Step = self:ParseExpr()
		end
		self:Expect("do", "for loop")
		local Saved = self:SaveLocals()
		local Callback = self:CurFunction()
		Callback.loopDepth += 1
		local Var = self:PushLocal(N1.v, N1.line)
		local Body = self:ParseBlock()
		Callback.loopDepth -= 1
		self:RestoreLocals(Saved)
		local Expr = self:ExpectMatch("end", "for", Start.line)
		return {
			k = "For",
			var = Var,
			from = From,
			to = To,
			step = Step,
			body = Body,
			line = Start.line,
			eline = Expr.eline,
		}
	end
	local Names = { N1 }
	if self.cur.t == ":" then
		self:Advance()
		self:ParseType()
	end
	while self:Accept(",") do
		Names[#Names + 1] = self:ExpectName("for loop")
		if self.cur.t == ":" then
			self:Advance()
			self:ParseType()
		end
	end
	self:Expect("in", "for loop")
	local Values = self:ParseExprList()
	self:Expect("do", "for loop")
	local Saved = self:SaveLocals()
	local Callback = self:CurFunction()
	Callback.loopDepth += 1
	local Vars = {}
	for Index, Count in Names do
		Vars[Index] = self:PushLocal(Count.v, Count.line)
	end
	local Body = self:ParseBlock()
	Callback.loopDepth -= 1
	self:RestoreLocals(Saved)
	local Expr = self:ExpectMatch("end", "for", Start.line)
	return { k = "ForIn", vars = Vars, values = Values, body = Body, line = Start.line, eline = Expr.eline }
end

function Parser:ParseFunctionStat(Native, StartTok)
	local Ft = self:Advance()
	local Start = StartTok or Ft
	local Nt = self:ExpectName("function name")
	local Debugname = Nt.v
	local Expr = self:ResolveName(Nt)
	while self.cur.t == "." do
		self:Advance()
		local Nm = self:ExpectName("field name")
		Debugname = Nm.v
		Expr = { k = "IndexName", expr = Expr, index = Nm.v, line = Expr.line, eline = Nm.eline, indexLine = Nm.line }
	end
	local Hasself = false
	if self.cur.t == ":" then
		self:Advance()
		local Nm = self:ExpectName("method name")
		Debugname = Nm.v
		Expr = { k = "IndexName", expr = Expr, index = Nm.v, line = Expr.line, eline = Nm.eline, indexLine = Nm.line }
		Hasself = true
	end
	local Func = self:ParseFunctionBody(Hasself, Ft, Debugname, Native)
	return { k = "FunctionStat", name = Expr, func = Func, line = Start.line, eline = Func.eline }
end

function Parser:ParseLocalFunction(Lt, Native)
	local Ft = self:Advance()
	local Nt = self:ExpectName("variable name")
	local Local = self:PushLocal(Nt.v, Nt.line)
	local Func = self:ParseFunctionBody(false, Ft, Nt.v, Native)
	return { k = "LocalFunction", name = Local, func = Func, line = Lt.line, eline = Func.eline }
end

function Parser:ParseLocal(Lt, IsConst)
	if not IsConst then
		self:Advance()
	end
	if self.cur.t == "function" then
		return self:ParseLocalFunction(Lt, false)
	end
	local Names = {}
	repeat
		local Nt = self:ExpectName("variable name")
		if self.cur.t == ":" then
			self:Advance()
			self:ParseType()
		end
		Names[#Names + 1] = Nt
	until not self:Accept(",")
	local Values = {}
	if self:Accept("=") then
		Values = self:ParseExprList()
	end
	local Vars = {}
	for Index, Count in Names do
		Vars[Index] = self:PushLocal(Count.v, Count.line)
	end
	local Last = Values[#Values]
	return {
		k = "LocalStat",
		vars = Vars,
		values = Values,
		line = Lt.line,
		eline = Last and Last.eline or Names[#Names].eline,
	}
end

function Parser:ParseReturn()
	local Start = self:Advance()
	local List = {}
	if not BlockEnd[self.cur.t] and self.cur.t ~= ";" then
		List = self:ParseExprList()
	end
	local Last = List[#List]
	return { k = "Return", list = List, line = Start.line, eline = Last and Last.eline or Start.eline }
end

function Parser:ParseAssignment(First)
	local Vars = { First }
	while self:Accept(",") do
		Vars[#Vars + 1] = self:ParsePrimaryExpr(true)
	end
	for _, Value in Vars do
		if Value.k ~= "Local" and Value.k ~= "Global" and Value.k ~= "IndexName" and Value.k ~= "IndexExpr" then
			Fail2(Value.line, "Assigned expression must be a variable or a field")
		end
	end
	self:Expect("=", "assignment")
	local Values = self:ParseExprList()
	return { k = "Assign", vars = Vars, values = Values, line = First.line, eline = Values[#Values].eline }
end

function Parser:ParseTypeAlias(Line)
	local Nt = self:ExpectName("type name")
	if self.cur.t == "<" then
		self:ParseGenericList()
	end
	self:Expect("=", "type alias")
	self:ParseType()
	return { k = "TypeAlias", line = Line, eline = self.prevLine }
end

function Parser:ParseExprList()
	local List = { self:ParseExpr() }
	while self:Accept(",") do
		List[#List + 1] = self:ParseExpr()
	end
	return List
end

function Parser:ParseExpr(Limit)
	Limit = Limit or 0
	local Tag = self.cur
	local Left
	local Uop = Unops[Tag.t]
	if Uop then
		self:Advance()
		local Sub = self:ParseExpr(8)
		Left = { k = "Unary", op = Uop, expr = Sub, line = Tag.line, eline = Sub.eline }
	else
		Left = self:ParseAssertionExpr()
	end
	while true do
		local Bt = self.cur.t
		local Info = Binpri[Bt]
		if not Info or Info[1] <= Limit then
			break
		end
		self:Advance()
		local Right = self:ParseExpr(Info[2])
		Left = { k = "Binary", op = Info[3], left = Left, right = Right, line = Left.line, eline = Right.eline }
	end
	return Left
end

function Parser:ParseAssertionExpr()
	local Expr = self:ParseSimpleExpr()
	if self.cur.t == "::" then
		self:Advance()
		self:ParseType()
		Expr = { k = "Assert", expr = Expr, line = Expr.line, eline = self.prevLine }
	end
	return Expr
end

function Parser:ParseSimpleExpr()
	local Tag = self.cur
	local Tt = Tag.t
	if Tt == "number" then
		self:Advance()
		return { k = "Num", value = Tag.v, line = Tag.line, eline = Tag.eline }
	elseif Tt == "integer" then
		self:Advance()
		return { k = "Int", hi = Tag.v.hi, lo = Tag.v.lo, line = Tag.line, eline = Tag.eline }
	elseif Tt == "string" then
		self:Advance()
		return { k = "Str", value = Tag.v, line = Tag.line, eline = Tag.eline }
	elseif Tt == "nil" then
		self:Advance()
		return { k = "Nil", line = Tag.line, eline = Tag.eline }
	elseif Tt == "true" or Tt == "false" then
		self:Advance()
		return { k = "Bool", value = Tt == "true", line = Tag.line, eline = Tag.eline }
	elseif Tt == "..." then
		self:Advance()
		if not self:CurFunction().vararg then
			Fail2(Tag.line, "Cannot use '...' outside of a vararg function")
		end
		return { k = "Varargs", line = Tag.line, eline = Tag.eline }
	elseif Tt == "{" then
		return self:ParseTable()
	elseif Tt == "function" then
		local Ft = self:Advance()
		return self:ParseFunctionBody(false, Ft, nil, false)
	elseif Tt == "@" then
		local AttrTok = self.cur
		local Native = self:ParseAttributes()
		local Ft = self.cur
		if Ft.t ~= "function" then
			Fail2(Ft.line, "Expected 'function' after attribute")
		end
		self:Advance()
		local Fnode = self:ParseFunctionBody(false, Ft, nil, Native)
		Fnode.line = AttrTok.line
		return Fnode
	elseif Tt == "if" then
		return self:ParseIfElseExpr()
	elseif Tt == "interpsimple" or Tt == "interpbegin" then
		return self:ParseInterp()
	end
	return self:ParsePrimaryExpr(false)
end

function Parser:ParseIfElseExpr()
	local Start = self:Advance()
	local Cond, Bind = self:ParseIfHead()
	self:Expect("then", "if then else expression")
	local Saved = self:SaveLocals()
	local Lv = Bind and self:PushLocal(Bind.v, Bind.line)
	local First = self:ParseExpr()
	self:RestoreLocals(Saved)
	local Block
	if self.cur.t == "elseif" then
		Block = self:ParseIfElseExpr()
	else
		self:Expect("else", "if then else expression")
		Block = self:ParseExpr()
	end
	return {
		k = "IfElse",
		condition = Cond,
		conditionLocal = Lv or nil,
		trueExpr = First,
		falseExpr = Block,
		line = Start.line,
		eline = Block.eline,
	}
end

function Parser:ParseInterp()
	local Tag = self:Advance()
	if Tag.t == "interpsimple" then
		return { k = "Str", value = Tag.v, line = Tag.line, eline = Tag.eline }
	end
	local Strings2, Exprs = { Tag.v }, {}
	while true do
		Exprs[#Exprs + 1] = self:ParseExpr()
		local Count = self.cur
		if Count.t == "interpmid" then
			self:Advance()
			Strings2[#Strings2 + 1] = Count.v
		elseif Count.t == "interpend" then
			self:Advance()
			Strings2[#Strings2 + 1] = Count.v
			break
		else
			Fail2(Count.line, "Malformed interpolated string, got " .. Describe(Count))
		end
	end
	return { k = "Interp", strings = Strings2, expressions = Exprs, line = Tag.line, eline = self.prevLine }
end

function Parser:ParseTable()
	local Start = self:Advance()
	local Items = {}
	while self.cur.t ~= "}" do
		local Tag = self.cur
		if Tag.t == "[" then
			self:Advance()
			local Key = self:ParseExpr()
			self:Expect("]", "table field")
			self:Expect("=", "table field")
			local Value = self:ParseExpr()
			Items[#Items + 1] = { kind = "General", key = Key, value = Value }
		elseif Tag.t == "name" and self:Peek(1).t == "=" then
			self:Advance()
			self:Advance()
			local Value = self:ParseExpr()
			if Value.k == "Function" then
				Value.debugname = Tag.v
			end
			Items[#Items + 1] = {
				kind = "Record",
				key = { k = "Str", value = Tag.v, line = Tag.line, eline = Tag.eline },
				value = Value,
			}
		else
			Items[#Items + 1] = { kind = "List", value = self:ParseExpr() }
		end
		if self.cur.t == "," or self.cur.t == ";" then
			self:Advance()
		elseif self.cur.t ~= "}" then
			Fail2(self.cur.line, "Expected ',' or '}' when parsing table constructor, got " .. Describe(self.cur))
		end
	end
	local Expr = self:ExpectMatch("}", "{", Start.line)
	return { k = "Table", items = Items, line = Start.line, eline = Expr.eline }
end

function Parser:ParseCallArgs(StartLine)
	local Tag = self.cur
	if Tag.t == "string" then
		self:Advance()
		return { { k = "Str", value = Tag.v, line = Tag.line, eline = Tag.eline } }, Tag.eline
	elseif Tag.t == "{" then
		local Tbl = self:ParseTable()
		return { Tbl }, Tbl.eline
	elseif Tag.t == "interpsimple" then
		local Expr = self:ParseInterp()
		return { Expr }, Expr.eline
	end
	self:Expect("(", "function call arguments")
	local Args = {}
	if self.cur.t ~= ")" then
		Args = self:ParseExprList()
	end
	local Expr = self:ExpectMatch(")", "(", Tag.line)
	return Args, Expr.eline
end

function Parser:ParsePrimaryExpr(AsStatement)
	local Tag = self.cur
	local Entry
	if Tag.t == "name" then
		self:Advance()
		Entry = self:ResolveName(Tag)
	elseif Tag.t == "(" then
		self:Advance()
		local Inner = self:ParseExpr()
		local Expr = self:ExpectMatch(")", "(", Tag.line)
		Entry = { k = "Group", expr = Inner, line = Tag.line, eline = Expr.eline }
	else
		Fail2(Tag.line, "Unexpected " .. Describe(Tag) .. " when parsing expression")
	end
	while true do
		local Item = self.cur
		local Ct = Item.t
		if Ct == "." then
			self:Advance()
			local Nm = self:ExpectName("field name")
			Entry = {
				k = "IndexName",
				expr = Entry,
				index = Nm.v,
				line = Entry.line,
				eline = Nm.eline,
				indexLine = Nm.line,
			}
		elseif Ct == "[" then
			self:Advance()
			local Idx = self:ParseExpr()
			local Expr = self:ExpectMatch("]", "[", Item.line)
			Entry = { k = "IndexExpr", expr = Entry, index = Idx, line = Entry.line, eline = Expr.eline }
		elseif Ct == ":" then
			self:Advance()
			local Nm = self:ExpectName("method name")
			local Callback = {
				k = "IndexName",
				expr = Entry,
				index = Nm.v,
				line = Entry.line,
				eline = Nm.eline,
				indexLine = Nm.line,
			}
			if self.cur.t == "<" and self:Peek(1).t == "<" then
				self:Advance()
				self:Advance()
				while self.cur.t ~= ">" do
					self:ParseType()
					if not self:Accept(",") then
						break
					end
				end
				self:Expect(">", "type instantiation")
				self:Expect(">", "type instantiation")
			end
			local Args, Eline = self:ParseCallArgs()
			Entry = { k = "Call", func = Callback, args = Args, self = true, line = Entry.line, eline = Eline }
		elseif Ct == "(" then
			if AsStatement and Item.line ~= self.prevLine then
				break
			end
			local Args, Eline = self:ParseCallArgs()
			Entry = { k = "Call", func = Entry, args = Args, self = false, line = Entry.line, eline = Eline }
		elseif Ct == "<" and self:Peek(1).t == "<" then
			self:Advance()
			self:Advance()
			while self.cur.t ~= ">" do
				self:ParseType()
				if not self:Accept(",") then
					break
				end
			end
			self:Expect(">", "type instantiation")
			self:Expect(">", "type instantiation")
		elseif Ct == "string" or Ct == "{" or Ct == "interpsimple" then
			local Args, Eline = self:ParseCallArgs()
			Entry = { k = "Call", func = Entry, args = Args, self = false, line = Entry.line, eline = Eline }
		else
			break
		end
	end
	return Entry
end

function Parser:ParseFunctionBody(Hasself, Ft, Debugname, Native)
	if self.cur.t == "<" then
		self:ParseGenericList()
	end
	local Open = self:Expect("(", "function")
	local Callback = { k = "Function", line = Ft.line, debugname = Debugname, hasNative = Native or false }
	local Depth = #self.functionStack
	local Frame = { loopDepth = 0, vararg = false }
	self.functionStack[Depth + 1] = Frame
	Callback.functionDepth = Depth
	local Saved = self:SaveLocals()
	if Hasself then
		Callback.self = self:PushLocal("self", Ft.line)
	end
	local Args = {}
	while self.cur.t ~= ")" do
		if self.cur.t == "..." then
			self:Advance()
			Frame.vararg = true
			if self.cur.t == ":" then
				self:Advance()
				self:ParseType()
			end
			break
		end
		local Nt = self:ExpectName("argument name")
		Args[#Args + 1] = self:PushLocal(Nt.v, Nt.line)
		if self.cur.t == ":" then
			self:Advance()
			self:ParseType()
		end
		if not self:Accept(",") then
			break
		end
	end
	self:ExpectMatch(")", "(", Open.line)
	if self.cur.t == ":" then
		self:Advance()
		self:ParseType()
	end
	Callback.args = Args
	Callback.vararg = Frame.vararg
	local First = self.cur
	local Stats = self:ParseStatements()
	local Expr = self:ExpectMatch("end", "function", Ft.line)
	Callback.body = { k = "Block", body = Stats, line = First.line, eline = Expr.eline }
	Callback.eline = Expr.eline
	self:RestoreLocals(Saved)
	self.functionStack[Depth + 1] = nil
	return Callback
end

function Parser:ParseGenericList()
	self:Expect("<", "generic list")
	while self.cur.t ~= ">" do
		self:ExpectName("generic name")
		if self.cur.t == "..." then
			self:Advance()
		end
		if self.cur.t == "=" then
			self:Advance()
			self:ParseType()
		end
		if not self:Accept(",") then
			break
		end
	end
	self:Expect(">", "generic list")
end

function Parser:ParseTypeParams()
	self:Expect("<", "type parameters")
	while self.cur.t ~= ">" do
		self:ParseType()
		if not self:Accept(",") then
			break
		end
	end
	self:Expect(">", "type parameters")
end

function Parser:ParseType()
	if self.cur.t == "|" or self.cur.t == "&" then
		self:Advance()
	end
	self:ParseSimpleType()
	while true do
		local Item = self.cur.t
		if Item == "?" then
			self:Advance()
		elseif Item == "|" or Item == "&" then
			self:Advance()
			self:ParseSimpleType()
		else
			break
		end
	end
end

function Parser:ParseParenTypeList()
	self:Expect("(", "type list")
	while self.cur.t ~= ")" do
		if self.cur.t == "..." then
			self:Advance()
			if self.cur.t ~= ")" then
				self:ParseType()
			end
		else
			if self.cur.t == "name" and self:Peek(1).t == ":" then
				self:Advance()
				self:Advance()
			end
			self:ParseType()
			if self.cur.t == "..." then
				self:Advance()
			end
		end
		if not self:Accept(",") then
			break
		end
	end
	self:Expect(")", "type list")
end

function Parser:ParseSimpleType()
	local Tag = self.cur
	local Tt = Tag.t
	if Tt == "nil" or Tt == "true" or Tt == "false" or Tt == "string" then
		self:Advance()
	elseif Tt == "name" then
		self:Advance()
		if Tag.v == "typeof" and self.cur.t == "(" then
			self:Advance()
			self:ParseExpr()
			self:Expect(")", "typeof")
			return
		end
		while self.cur.t == "." do
			self:Advance()
			self:ExpectName("type name")
		end
		if self.cur.t == "<" then
			self:ParseTypeParams()
		end
		if self.cur.t == "..." then
			self:Advance()
		end
	elseif Tt == "{" then
		self:Advance()
		while self.cur.t ~= "}" do
			local Item = self.cur
			if Item.t == "[" then
				self:Advance()
				self:ParseType()
				self:Expect("]", "table type")
				self:Expect(":", "table type")
				self:ParseType()
			elseif Item.t == "name" and self:Peek(1).t == ":" then
				self:Advance()
				self:Advance()
				self:ParseType()
			elseif
				Item.t == "name"
				and (Item.v == "read" or Item.v == "write")
				and self:Peek(1).t == "name"
				and self:Peek(2).t == ":"
			then
				self:Advance()
				self:Advance()
				self:Advance()
				self:ParseType()
			elseif Item.t == "name" and (Item.v == "read" or Item.v == "write") and self:Peek(1).t == "[" then
				self:Advance()
			else
				self:ParseType()
			end
			if self.cur.t == "," or self.cur.t == ";" then
				self:Advance()
			elseif self.cur.t ~= "}" then
				Fail2(self.cur.line, "Expected '}' when parsing table type, got " .. Describe(self.cur))
			end
		end
		self:Expect("}", "table type")
	elseif Tt == "(" or Tt == "<" then
		if Tt == "<" then
			self:ParseGenericList()
		end
		self:ParseParenTypeList()
		if self.cur.t == "->" then
			self:Advance()
			self:ParseType()
		end
	elseif Tt == "..." then
		self:Advance()
		self:ParseType()
	else
		Fail2(Tag.line, "Expected type, got " .. Describe(Tag))
	end
end

function Parser.Parse(Lexer2)
	local self = Parser.New(Lexer2)
	self.functionStack[1] = { loopDepth = 0, vararg = true }
	local First = self.cur
	local Body = self:ParseStatements()
	if self.cur.t ~= "eof" then
		Fail2(self.cur.line, "Expected <eof>, got " .. Describe(self.cur))
	end
	return { k = "Block", body = Body, line = First.line, eline = self.cur.line }, Lexer2.hotcomments
end

return Parser
end)()

modules["Builder"] = (function()
local Builder = {}
Builder.__index = Builder
local DefaultVersion = 6
local MaxConstants = 8388608
local MaxJump = 8388608

local function Varint(Count)
	if Count < 128 then
		return cstringchar(Count)
	end
	local Out = {}
	while Count >= 128 do
		Out[#Out + 1] = cstringchar(cbit32bor(cbit32band(Count, 127), 128))
		Count = cmathfloor(Count / 128)
	end
	Out[#Out + 1] = cstringchar(Count)
	return ctableconcat(Out)
end

function Builder.New(Version)
	local self = setmetatable({}, Builder)
	self.version = Version or DefaultVersion
	self.typeVersion = self.version >= 5 and 3 or (self.version == 4 and 2 or 0)
	self.functions = {}
	self.stringIndex = {}
	self.stringList = {}
	self.mainFunction = 0
	self.current = nil
	return self
end

function Builder.GetStringHash(Str)
	local Len = #Str
	local Hash = Len
	for Index = Len, 1, -1 do
		Hash = cbit32bxor(Hash, (cbit32lshift(Hash, 5) + cbit32rshift(Hash, 2) + cstringbyte(Str, Index)) % 4294967296)
	end
	return cbit32band(Hash, 255)
end

function Builder.GetImportId(Id0, Id1, Id2)
	if Id2 then
		return 3 * 1073741824 + Id0 * 1048576 + Id1 * 1024 + Id2
	elseif Id1 then
		return 2 * 1073741824 + Id0 * 1048576 + Id1 * 1024
	end
	return 1073741824 + Id0 * 1048576
end

function Builder:AddString(Str)
	local Idx = self.stringIndex[Str]
	if not Idx then
		Idx = #self.stringList + 1
		self.stringList[Idx] = Str
		self.stringIndex[Str] = Idx
	end
	return Idx
end

function Builder:BeginFunction(Numparams, Isvararg)
	local Id = #self.functions
	self.functions[Id + 1] = { numparams = Numparams, isvararg = Isvararg, debugname = 0, linedefined = 0 }
	self.current = {
		id = Id,
		insns = {},
		lines = {},
		constants = {},
		constantMap = {},
		protos = {},
		protoMap = {},
		jumps = {},
		shapes = {},
		shapeMap = {},
		debugLocals = {},
		debugUpvals = {},
		debugLine = 0,
		hasLongJumps = false,
		feedback = {},
	}
	return Id
end

local function AddConstant(self, Key, Value)
	local Item = self.current
	local Cached = Item.constantMap[Key]
	if Cached then
		return Cached
	end
	local Id = #Item.constants
	if Id >= MaxConstants then
		return -1
	end
	Item.constantMap[Key] = Id
	Item.constants[Id + 1] = Value
	return Id
end

function Builder:AddConstantNil()
	return AddConstant(self, "z", { t = "nil" })
end

function Builder:AddConstantBoolean(Block)
	return AddConstant(self, Block and "bt" or "bf", { t = "boolean", v = Block })
end

function Builder:AddConstantNumber(Count)
	return AddConstant(self, "n" .. cstringpack("<d", Count), { t = "number", v = Count })
end

function Builder:AddConstantString(Str)
	local Idx = self:AddString(Str)
	return AddConstant(self, "s" .. Idx, { t = "string", v = Idx })
end

function Builder:AddConstantInteger(Hi, Lo)
	return AddConstant(self, "I" .. Hi .. "," .. Lo, { t = "integer", hi = Hi, lo = Lo })
end

function Builder:AddImport(Iid)
	return AddConstant(self, "i" .. Iid, { t = "import", v = Iid })
end

function Builder:AddConstantClosure(Fid)
	return AddConstant(self, "c" .. Fid, { t = "closure", v = Fid })
end

function Builder:AddConstantTable(Keys, Consts)
	local Item = self.current
	local Key = ctableconcat(Keys, ",") .. (Consts and ("|" .. ctableconcat(Consts, ",")) or "")
	local Cached = Item.shapeMap[Key]
	if Cached then
		return Cached
	end
	local Id = #Item.constants
	if Id >= MaxConstants then
		return -1
	end
	Item.shapeMap[Key] = Id
	Item.constants[Id + 1] = { t = "table", keys = Keys, consts = Consts }
	return Id
end

function Builder:AddChildFunction(Fid)
	local Item = self.current
	local Cached = Item.protoMap[Fid]
	if Cached then
		return Cached
	end
	local Id = #Item.protos
	if Id >= 32768 then
		return -1
	end
	Item.protoMap[Fid] = Id
	Item.protos[Id + 1] = Fid
	return Id
end

function Builder:EmitABC(Op, First, Block, Cc)
	local Item = self.current
	local Count = #Item.insns + 1
	Item.insns[Count] = Op + First * 256 + Block * 65536 + Cc * 16777216
	Item.lines[Count] = Item.debugLine
end

function Builder:EmitAD(Op, First, Data)
	local Item = self.current
	local Count = #Item.insns + 1
	Item.insns[Count] = Op + First * 256 + cbit32band(Data, 65535) * 65536
	Item.lines[Count] = Item.debugLine
end

function Builder:EmitE(Op, Expr)
	local Item = self.current
	local Count = #Item.insns + 1
	Item.insns[Count] = Op + cbit32band(Expr, 16777215) * 256
	Item.lines[Count] = Item.debugLine
end

function Builder:EmitAux(Aux)
	local Item = self.current
	local Count = #Item.insns + 1
	Item.insns[Count] = Aux % 4294967296
	Item.lines[Count] = Item.debugLine
end

function Builder:AddCallTargetSlot(Pc)
	local Item = self.current
	Item.feedback[#Item.feedback + 1] = { pc = Pc }
	return #Item.feedback - 1
end

function Builder:LastInstruction()
	local Item = self.current
	return Item.insns[#Item.insns]
end

function Builder:UndoEmit()
	local Item = self.current
	local Count = #Item.insns
	Item.insns[Count] = nil
	Item.lines[Count] = nil
end

function Builder:EmitLabel()
	return #self.current.insns
end

function Builder:GetInstructionCount()
	return #self.current.insns
end

function Builder:GetDebugPC()
	return #self.current.insns
end

function Builder:LastInstruction()
	local Item = self.current
	return Item.insns[#Item.insns]
end

function Builder:PatchJumpD(JumpLabel, TargetLabel)
	local Item = self.current
	local Offset = TargetLabel - JumpLabel - 1
	if Offset >= -32768 and Offset <= 32767 then
		Item.insns[JumpLabel + 1] = cbit32bor(Item.insns[JumpLabel + 1], cbit32lshift(cbit32band(Offset, 65535), 16))
	elseif cmathabs(Offset) < MaxJump then
		Item.hasLongJumps = true
	else
		return false
	end
	Item.jumps[#Item.jumps + 1] = { source = JumpLabel, target = TargetLabel }
	return true
end

function Builder:PatchSkipC(JumpLabel, TargetLabel)
	local Item = self.current
	local Offset = TargetLabel - JumpLabel - 1
	if Offset < 0 or Offset > 255 then
		return false
	end
	Item.insns[JumpLabel + 1] = cbit32bor(Item.insns[JumpLabel + 1], cbit32lshift(Offset, 24))
	return true
end

function Builder:SetDebugFunctionName(Name)
	self.functions[self.current.id + 1].debugname = self:AddString(Name)
end

function Builder:SetDebugFunctionLineDefined(Line)
	self.functions[self.current.id + 1].linedefined = Line
end

function Builder:SetDebugLine(Line)
	self.current.debugLine = Line
end

function Builder:PushDebugLocal(Name, Reg, Startpc, Endpc)
	local Item = self.current
	Item.debugLocals[#Item.debugLocals + 1] =
		{ name = self:AddString(Name), reg = Reg, startpc = Startpc, endpc = Endpc }
end

function Builder:PushDebugUpval(Name)
	local Item = self.current
	Item.debugUpvals[#Item.debugUpvals + 1] = { name = self:AddString(Name) }
end

local OpJump, OpReturn, OpJumpx = 23, 22, 67

function Builder:FoldJumps()
	local Item = self.current
	if Item.hasLongJumps then
		return
	end
	local Insns = Item.insns
	for _, Jump in Item.jumps do
		local Jl = Jump.source
		local Ji = Insns[Jl + 1]
		local Data = cbit32band(cbit32rshift(Ji, 16), 65535)
		if Data >= 32768 then
			Data -= 65536
		end
		local Tl = Jl + 1 + Data
		local Ti = Insns[Tl + 1]
		while cbit32band(Ti, 255) == OpJump do
			local Td = cbit32band(cbit32rshift(Ti, 16), 65535)
			if Td >= 32768 then
				break
			end
			Tl = Tl + 1 + Td
			Ti = Insns[Tl + 1]
		end
		local Offset = Tl - Jl - 1
		if cbit32band(Ji, 255) == OpJump and cbit32band(Ti, 255) == OpReturn then
			Insns[Jl + 1] = Ti
		elseif Offset >= -32768 and Offset <= 32767 then
			Insns[Jl + 1] = cbit32bor(cbit32band(Ji, 65535), cbit32lshift(cbit32band(Offset, 65535), 16))
		end
		Jump.target = Tl
	end
end

local Oplen2 = {}

for _, Op in
	{
		7,
		8,
		12,
		15,
		16,
		20,
		27,
		28,
		29,
		30,
		31,
		32,
		5,
		63,
		56,
		57,
		58,
		59,
		60,
		61,
		74,
		75,
		76,
		77,
		78,
		79,
		80,
		81,
		18,
		14,
	}
do
	Oplen2[Op] = false
end

function Builder:SetOpLengths(Lens)
	self.opLen = Lens
end

function Builder:ExpandJumps()
	local Item = self.current
	if not Item.hasLongJumps then
		return true
	end
	local Insns, Lines = Item.insns, Item.lines
	ctablesort(Item.jumps, function(First, Block)
		return First.source < Block.source
	end)
	local Constant = cmathfloor(32767 / 3)
	local Remap = {}
	local Newins, Newlines = {}, {}
	local Cj = 1
	local Jumps = Item.jumps
	local Index = 1
	local OpLen = self.opLen
	while Index <= #Insns do
		local Op = cbit32band(Insns[Index], 255)
		if Jumps[Cj] and Jumps[Cj].source == Index - 1 then
			local Offset = Jumps[Cj].target - Jumps[Cj].source - 1
			if cmathabs(Offset) >= Constant then
				Newins[#Newins + 1] = OpJump + 65536
				Newins[#Newins + 1] = OpJumpx
				Newlines[#Newlines + 1] = Lines[Index]
				Newlines[#Newlines + 1] = Lines[Index]
			end
			Cj += 1
		end
		local Len = OpLen[Op] or 1
		for _ = 1, Len do
			Remap[Index - 1] = #Newins
			Newins[#Newins + 1] = Insns[Index]
			Newlines[#Newlines + 1] = Lines[Index]
			Index += 1
		end
	end
	for _, Jump in Jumps do
		local Offset = Jump.target - Jump.source - 1
		local Newoffset = Remap[Jump.target] - Remap[Jump.source] - 1
		if cmathabs(Newoffset) + 1 >= MaxJump then
			return false
		elseif cmathabs(Offset) >= Constant then
			local Pt = Remap[Jump.source] - 1
			local Pj = Remap[Jump.source]
			Newins[Pt + 1] =
				cbit32bor(cbit32band(Newins[Pt + 1], 255), cbit32lshift(cbit32band(Newoffset + 1, 16777215), 8))
			Newins[Pj + 1] = cbit32bor(cbit32band(Newins[Pj + 1], 65535), cbit32lshift(cbit32band(-2, 65535), 16))
		else
			local Pos = Remap[Jump.source]
			Newins[Pos + 1] =
				cbit32bor(cbit32band(Newins[Pos + 1], 65535), cbit32lshift(cbit32band(Newoffset, 65535), 16))
		end
	end
	Item.insns, Item.lines = Newins, Newlines
	for _, Fb in Item.feedback do
		Fb.pc = Remap[Fb.pc]
	end
	for _, Dl in Item.debugLocals do
		if Dl.startpc ~= Dl.endpc then
			Dl.endpc = Remap[Dl.endpc - 1] + 1
		else
			Dl.endpc = Remap[Dl.endpc]
		end
		Dl.startpc = Remap[Dl.startpc]
	end
	return true
end

local function WriteLineInfo(Lines)
	local Count = #Lines
	local function Log2(Value)
		local Reg = 0
		Value = cmathfloor(Value / 2)
		while Value > 0 do
			Reg += 1
			Value = cmathfloor(Value / 2)
		end
		return Reg
	end
	local Span = 16777216
	local Offset = 1
	while Offset <= Count do
		local Nxt = Offset
		local Mn, Mx = Lines[Offset], Lines[Offset]
		while Nxt <= Count and Nxt < Offset + Span do
			local Local = Lines[Nxt]
			if Local < Mn then
				Mn = Local
			end
			if Local > Mx then
				Mx = Local
			end
			if Mx - Mn > 255 then
				break
			end
			Nxt += 1
		end
		if Nxt <= Count and Nxt - Offset < Span then
			Span = 2 ^ Log2(Nxt - Offset)
		end
		Offset += Span
	end
	local Logspan = Log2(Span)
	local Baseline = {}
	local Off = 1
	while Off <= Count do
		local Mn = Lines[Off]
		local Nxt = Off
		while Nxt <= Count and Nxt < Off + Span do
			if Lines[Nxt] < Mn then
				Mn = Lines[Nxt]
			end
			Nxt += 1
		end
		Baseline[#Baseline + 1] = Mn
		Off += Span
	end
	local Out = { cstringchar(Logspan) }
	local Last = 0
	for Index = 1, Count do
		local Delta = Lines[Index] - Baseline[cmathfloor((Index - 1) / Span) + 1]
		Out[#Out + 1] = cstringchar((Delta - Last) % 256)
		Last = Delta % 256
	end
	local LastLine = 0
	for Index = 1, #Baseline do
		Out[#Out + 1] = cstringpack("<i4", Baseline[Index] - LastLine)
		LastLine = Baseline[Index]
	end
	return ctableconcat(Out)
end

function Builder:EndFunction(Maxstack, Numupvalues, Flags, CostBytes)
	local Item = self.current
	local Func = self.functions[Item.id + 1]
	local Out = {}
	local function Add(Str)
		Out[#Out + 1] = Str
	end
	local Version = self.version
	if Version >= 4 then
		Add(cstringchar(Maxstack, Func.numparams, Numupvalues, Func.isvararg and 1 or 0, Flags or 0))
		Add(Varint(#(Func.typeinfo or "")))
		if Func.typeinfo then
			Add(Func.typeinfo)
		end
	else
		Add(cstringchar(Maxstack, Func.numparams, Numupvalues, Func.isvararg and 1 or 0))
	end
	Add(Varint(#Item.insns))
	for _, Insn in Item.insns do
		Add(cstringpack("<I4", Insn))
	end
	Add(Varint(#Item.constants))
	for _, Key in Item.constants do
		local Tag = Key.t
		if Tag == "nil" then
			Add("\0")
		elseif Tag == "boolean" then
			Add(Key.v and "\1\1" or "\1\0")
		elseif Tag == "number" then
			Add("\2" .. cstringpack("<d", Key.v))
		elseif Tag == "string" then
			Add("\3" .. Varint(Key.v))
		elseif Tag == "integer" then
			local Hi, Lo = Key.hi, Key.lo
			local Neg = Hi >= 2147483648
			if Neg then
				Lo = (4294967296 - Lo) % 4294967296
				Hi = (4294967295 - Hi + (Lo == 0 and 1 or 0)) % 4294967296
			end
			local Bytes = {}
			repeat
				local Low7 = Lo % 128
				Lo = cmathfloor(Lo / 128) + (Hi % 128) * 33554432
				Hi = cmathfloor(Hi / 128)
				if Hi > 0 or Lo > 0 then
					Low7 += 128
				end
				Bytes[#Bytes + 1] = cstringchar(Low7)
			until Hi == 0 and Lo == 0
			Add("\9" .. (Neg and "\1" or "\0") .. ctableconcat(Bytes))
		elseif Tag == "import" then
			Add("\4" .. cstringpack("<I4", Key.v))
		elseif Tag == "table" then
			if Key.consts then
				Add("\8" .. Varint(#Key.keys))
				for Index, Kind in Key.keys do
					Add(Varint(Kind) .. cstringpack("<i4", Key.consts[Index]))
				end
			else
				Add("\5" .. Varint(#Key.keys))
				for _, Kind in Key.keys do
					Add(Varint(Kind))
				end
			end
		elseif Tag == "closure" then
			Add("\6" .. Varint(Key.v))
		end
	end
	Add(Varint(#Item.protos))
	for _, Pos in Item.protos do
		Add(Varint(Pos))
	end
	Add(Varint(Func.linedefined))
	Add(Varint(Func.debugname))
	local HasLines = #Item.lines > 0
	for _, Local in Item.lines do
		if Local == 0 then
			HasLines = false
			break
		end
	end
	if HasLines then
		Add("\1")
		Add(WriteLineInfo(Item.lines))
	else
		Add("\0")
	end
	if #Item.debugLocals > 0 or #Item.debugUpvals > 0 then
		Add("\1")
		Add(Varint(#Item.debugLocals))
		for _, Local in Item.debugLocals do
			Add(Varint(Local.name) .. Varint(Local.startpc) .. Varint(Local.endpc) .. cstringchar(Local.reg))
		end
		Add(Varint(#Item.debugUpvals))
		for _, Upval in Item.debugUpvals do
			Add(Varint(Upval.name))
		end
	else
		Add("\0")
	end
	if Version >= 11 then
		Add(Varint(#Item.feedback))
		for _, Fb in Item.feedback do
			Add("\0" .. Varint(Fb.pc))
		end
	end
	if Version >= 12 and cbit32band(Flags or 0, 8) ~= 0 then
		Add(CostBytes or "\0")
	end
	local Body = ctableconcat(Out)
	if Version >= 12 then
		Body = Varint(#Body) .. Body
	end
	Func.data = Body
	self.current = nil
end

function Builder:SetFunctionTypeInfo(Bytes)
	self.functions[self.current.id + 1].typeinfo = Bytes
end

function Builder:SetMainFunction(Fid)
	self.mainFunction = Fid
end

function Builder:Finalize()
	local Out = {}
	if self.version >= 4 then
		Out[1] = cstringchar(self.version, self.typeVersion)
	else
		Out[1] = cstringchar(self.version)
	end
	Out[#Out + 1] = Varint(#self.stringList)
	for _, Str in self.stringList do
		Out[#Out + 1] = Varint(#Str)
		Out[#Out + 1] = Str
	end
	if self.typeVersion == 3 then
		Out[#Out + 1] = "\0"
	end
	Out[#Out + 1] = Varint(#self.functions)
	for _, Func in self.functions do
		Out[#Out + 1] = Func.data
	end
	Out[#Out + 1] = Varint(self.mainFunction)
	return ctableconcat(Out)
end

Builder.getError = function(Message)
	return "\0" .. Message
end

return Builder
end)()

modules["CompilerConstants"] = (function()
local Op = {
	NOP = 0,
	BREAK = 1,
	LOADNIL = 2,
	LOADB = 3,
	LOADN = 4,
	LOADK = 5,
	MOVE = 6,
	GETGLOBAL = 7,
	SETGLOBAL = 8,
	GETUPVAL = 9,
	SETUPVAL = 10,
	CLOSEUPVALS = 11,
	GETIMPORT = 12,
	GETTABLE = 13,
	SETTABLE = 14,
	GETTABLEKS = 15,
	SETTABLEKS = 16,
	GETTABLEN = 17,
	SETTABLEN = 18,
	NEWCLOSURE = 19,
	NAMECALL = 20,
	CALL = 21,
	RETURN = 22,
	JUMP = 23,
	JUMPBACK = 24,
	JUMPIF = 25,
	JUMPIFNOT = 26,
	JUMPIFEQ = 27,
	JUMPIFLE = 28,
	JUMPIFLT = 29,
	JUMPIFNOTEQ = 30,
	JUMPIFNOTLE = 31,
	JUMPIFNOTLT = 32,
	ADD = 33,
	SUB = 34,
	MUL = 35,
	DIV = 36,
	MOD = 37,
	POW = 38,
	ADDK = 39,
	SUBK = 40,
	MULK = 41,
	DIVK = 42,
	MODK = 43,
	POWK = 44,
	AND = 45,
	OR = 46,
	ANDK = 47,
	ORK = 48,
	CONCAT = 49,
	NOT = 50,
	MINUS = 51,
	LENGTH = 52,
	NEWTABLE = 53,
	DUPTABLE = 54,
	SETLIST = 55,
	FORNPREP = 56,
	FORNLOOP = 57,
	FORGLOOP = 58,
	FORGPREP_INEXT = 59,
	FASTCALL3 = 60,
	FORGPREP_NEXT = 61,
	NATIVECALL = 62,
	GETVARARGS = 63,
	DUPCLOSURE = 64,
	PREPVARARGS = 65,
	LOADKX = 66,
	JUMPX = 67,
	FASTCALL = 68,
	COVERAGE = 69,
	CAPTURE = 70,
	SUBRK = 71,
	DIVRK = 72,
	FASTCALL1 = 73,
	FASTCALL2 = 74,
	FASTCALL2K = 75,
	FORGPREP = 76,
	JUMPXEQKNIL = 77,
	JUMPXEQKB = 78,
	JUMPXEQKN = 79,
	JUMPXEQKS = 80,
	IDIV = 81,
	IDIVK = 82,
	CALLFB = 87,
	FASTPCALL = 89,
}

local Lbf = {
	ASSERT = 1,
	MATH_ABS = 2,
	MATH_ACOS = 3,
	MATH_ASIN = 4,
	MATH_ATAN2 = 5,
	MATH_ATAN = 6,
	MATH_CEIL = 7,
	MATH_COSH = 8,
	MATH_COS = 9,
	MATH_DEG = 10,
	MATH_EXP = 11,
	MATH_FLOOR = 12,
	MATH_FMOD = 13,
	MATH_FREXP = 14,
	MATH_LDEXP = 15,
	MATH_LOG10 = 16,
	MATH_LOG = 17,
	MATH_MAX = 18,
	MATH_MIN = 19,
	MATH_MODF = 20,
	MATH_POW = 21,
	MATH_RAD = 22,
	MATH_SINH = 23,
	MATH_SIN = 24,
	MATH_SQRT = 25,
	MATH_TANH = 26,
	MATH_TAN = 27,
	BIT32_ARSHIFT = 28,
	BIT32_BAND = 29,
	BIT32_BNOT = 30,
	BIT32_BOR = 31,
	BIT32_BXOR = 32,
	BIT32_BTEST = 33,
	BIT32_EXTRACT = 34,
	BIT32_LROTATE = 35,
	BIT32_LSHIFT = 36,
	BIT32_REPLACE = 37,
	BIT32_RROTATE = 38,
	BIT32_RSHIFT = 39,
	TYPE = 40,
	STRING_BYTE = 41,
	STRING_CHAR = 42,
	STRING_LEN = 43,
	TYPEOF = 44,
	STRING_SUB = 45,
	MATH_CLAMP = 46,
	MATH_SIGN = 47,
	MATH_ROUND = 48,
	RAWSET = 49,
	RAWGET = 50,
	RAWEQUAL = 51,
	TABLE_INSERT = 52,
	TABLE_UNPACK = 53,
	VECTOR = 54,
	BIT32_COUNTLZ = 55,
	BIT32_COUNTRZ = 56,
	SELECT_VARARG = 57,
	RAWLEN = 58,
	BIT32_EXTRACTK = 59,
	GETMETATABLE = 60,
	SETMETATABLE = 61,
	TONUMBER = 62,
	TOSTRING = 63,
	BIT32_BYTESWAP = 64,
	BUFFER_READI8 = 65,
	BUFFER_READU8 = 66,
	BUFFER_WRITEU8 = 67,
	BUFFER_READI16 = 68,
	BUFFER_READU16 = 69,
	BUFFER_WRITEU16 = 70,
	BUFFER_READI32 = 71,
	BUFFER_READU32 = 72,
	BUFFER_WRITEU32 = 73,
	BUFFER_READF32 = 74,
	BUFFER_WRITEF32 = 75,
	BUFFER_READF64 = 76,
	BUFFER_WRITEF64 = 77,
	VECTOR_MAGNITUDE = 78,
	VECTOR_NORMALIZE = 79,
	VECTOR_CROSS = 80,
	VECTOR_DOT = 81,
	VECTOR_FLOOR = 82,
	VECTOR_CEIL = 83,
	VECTOR_ABS = 84,
	VECTOR_SIGN = 85,
	VECTOR_CLAMP = 86,
	VECTOR_MIN = 87,
	VECTOR_MAX = 88,
	MATH_LERP = 89,
	VECTOR_LERP = 90,
	MATH_ISNAN = 91,
	MATH_ISINF = 92,
	MATH_ISFINITE = 93,
	TABLE_CREATE = 133,
	TABLE_CLEAR = 134,
}

return {
	Lbf = Lbf,
	Op = Op,
}
end)()

modules["AstUtils"] = (function()
local CompilerConstants = modules["CompilerConstants"]

local Lbf = CompilerConstants.Lbf

local function Raise(Line, Fmt, ...)
	error(cstringformat(":%d: ", Line or 0) .. cstringformat(Fmt, ...), 0)
end

local ChildVisitors = {
	Call = function(Node, Visit)
		Visit(Node.func)
		for _, Child in Node.args do
			Visit(Child)
		end
	end,
	IndexName = function(Node, Visit)
		Visit(Node.expr)
	end,
	Assert = function(Node, Visit)
		Visit(Node.expr)
	end,
	Group = function(Node, Visit)
		Visit(Node.expr)
	end,
	Unary = function(Node, Visit)
		Visit(Node.expr)
	end,
	IndexExpr = function(Node, Visit)
		Visit(Node.expr)
		Visit(Node.index)
	end,
	Function = function(Node, Visit)
		Visit(Node.body)
	end,
	Table = function(Node, Visit)
		for _, Item in Node.items do
			if Item.key then
				Visit(Item.key)
			end
			Visit(Item.value)
		end
	end,
	Binary = function(Node, Visit)
		Visit(Node.left)
		Visit(Node.right)
	end,
	IfElse = function(Node, Visit)
		Visit(Node.condition)
		Visit(Node.trueExpr)
		Visit(Node.falseExpr)
	end,
	Interp = function(Node, Visit)
		for _, Child in Node.expressions do
			Visit(Child)
		end
	end,
	Block = function(Node, Visit)
		for _, Child in Node.body do
			Visit(Child)
		end
	end,
	If = function(Node, Visit)
		Visit(Node.condition)
		Visit(Node.thenbody)
		if Node.elsebody then
			Visit(Node.elsebody)
		end
	end,
	While = function(Node, Visit)
		Visit(Node.condition)
		Visit(Node.body)
	end,
	Repeat = function(Node, Visit)
		Visit(Node.body)
		Visit(Node.condition)
	end,
	Return = function(Node, Visit)
		for _, Child in Node.list do
			Visit(Child)
		end
	end,
	ExprStat = function(Node, Visit)
		Visit(Node.expr)
	end,
	LocalStat = function(Node, Visit)
		for _, Child in Node.values do
			Visit(Child)
		end
	end,
	For = function(Node, Visit)
		Visit(Node.from)
		Visit(Node.to)
		if Node.step then
			Visit(Node.step)
		end
		Visit(Node.body)
	end,
	ForIn = function(Node, Visit)
		for _, Child in Node.values do
			Visit(Child)
		end
		Visit(Node.body)
	end,
	Assign = function(Node, Visit)
		for _, Child in Node.vars do
			Visit(Child)
		end
		for _, Child in Node.values do
			Visit(Child)
		end
	end,
	CompoundAssign = function(Node, Visit)
		Visit(Node.var)
		Visit(Node.value)
	end,
	FunctionStat = function(Node, Visit)
		Visit(Node.name)
		Visit(Node.func)
	end,
	LocalFunction = function(Node, Visit)
		Visit(Node.func)
	end,
}

local function ForEachChild(Node, Visit)
	local Visitor = ChildVisitors[Node.k]
	if Visitor then
		Visitor(Node, Visit)
	end
end

local function CollectFunctions(Node, List)
	ForEachChild(Node, function(Item)
		CollectFunctions(Item, List)
	end)
	if Node.k == "Function" then
		List[#List + 1] = Node
	end
end

local BuiltinIds = {}

local function Reg2(Prefix, Names)
	for _, Count in Names do
		BuiltinIds[Prefix .. Count] = Lbf[(Prefix == "" and "" or Prefix:sub(1, -2):upper() .. "_") .. Count:upper()]
	end
end

for _, Count in
	{
		"assert",
		"type",
		"typeof",
		"rawset",
		"rawget",
		"rawequal",
		"rawlen",
		"getmetatable",
		"setmetatable",
		"tonumber",
		"tostring",
	}
do
	BuiltinIds[Count] = Lbf[Count:upper()]
end

BuiltinIds["unpack"] = Lbf.TABLE_UNPACK
BuiltinIds["select"] = Lbf.SELECT_VARARG

Reg2("math.", {
	"abs",
	"acos",
	"asin",
	"atan2",
	"atan",
	"ceil",
	"cosh",
	"cos",
	"deg",
	"exp",
	"floor",
	"fmod",
	"frexp",
	"ldexp",
	"log10",
	"log",
	"max",
	"min",
	"modf",
	"pow",
	"rad",
	"sinh",
	"sin",
	"sqrt",
	"tanh",
	"tan",
	"clamp",
	"sign",
	"round",
	"lerp",
	"isnan",
	"isinf",
	"isfinite",
})

Reg2("bit32.", {
	"arshift",
	"band",
	"bnot",
	"bor",
	"bxor",
	"btest",
	"extract",
	"lrotate",
	"lshift",
	"replace",
	"rrotate",
	"rshift",
	"countlz",
	"countrz",
	"byteswap",
})

Reg2("string.", { "byte", "char", "len", "sub" })
Reg2("table.", { "insert", "unpack", "create", "clear" })
BuiltinIds["buffer.readi8"] = Lbf.BUFFER_READI8
BuiltinIds["buffer.readu8"] = Lbf.BUFFER_READU8
BuiltinIds["buffer.writei8"] = Lbf.BUFFER_WRITEU8
BuiltinIds["buffer.writeu8"] = Lbf.BUFFER_WRITEU8
BuiltinIds["buffer.readi16"] = Lbf.BUFFER_READI16
BuiltinIds["buffer.readu16"] = Lbf.BUFFER_READU16
BuiltinIds["buffer.writei16"] = Lbf.BUFFER_WRITEU16
BuiltinIds["buffer.writeu16"] = Lbf.BUFFER_WRITEU16
BuiltinIds["buffer.readi32"] = Lbf.BUFFER_READI32
BuiltinIds["buffer.readu32"] = Lbf.BUFFER_READU32
BuiltinIds["buffer.writei32"] = Lbf.BUFFER_WRITEU32
BuiltinIds["buffer.writeu32"] = Lbf.BUFFER_WRITEU32
BuiltinIds["buffer.readf32"] = Lbf.BUFFER_READF32
BuiltinIds["buffer.writef32"] = Lbf.BUFFER_WRITEF32
BuiltinIds["buffer.readf64"] = Lbf.BUFFER_READF64
BuiltinIds["buffer.writef64"] = Lbf.BUFFER_WRITEF64

for _, Count in
	{ "magnitude", "normalize", "cross", "dot", "floor", "ceil", "abs", "sign", "clamp", "min", "max", "lerp" }
do
	BuiltinIds["vector." .. Count] = Lbf["VECTOR_" .. Count:upper()]
end

BuiltinIds["vector.create"] = Lbf.VECTOR

return {
	BuiltinIds = BuiltinIds,
	CollectFunctions = CollectFunctions,
	ForEachChild = ForEachChild,
	Raise = Raise,
}
end)()

modules["CompilerBase"] = (function()
local Compiler = {}

return {
	Compiler = Compiler,
}
end)()

modules["Analysis"] = (function()
local AstUtils = modules["AstUtils"]
local CompilerBase = modules["CompilerBase"]
local CompilerConstants = modules["CompilerConstants"]

local BuiltinIds = AstUtils.BuiltinIds
local ForEachChild = AstUtils.ForEachChild
local Compiler = CompilerBase.Compiler
local Lbf = CompilerConstants.Lbf

Compiler.__index = Compiler

local function NewCompiler(Builder2, Options)
	local self = setmetatable({}, Compiler)
	self.b = Builder2
	self.opt = Options.optimizationLevel
	self.cov = Options.coverageLevel or 0
	self.inlineFrames = {}
	self.version = Options.version or 6
	self.dbg = Options.debugLevel
	self.constants = {}
	self.variables = {}
	self.globals = { _G = "Mutable" }
	self.builtins = {}
	self.tableShapes = {}
	self.shapeTables = {}
	self.shapeFields = {}
	self.shapeLoops = {}
	self.locals = {}
	self.locstants = {}
	self.functions = {}
	self.upvals = {}
	self.localStack = {}
	self.constantTables = {}
	self.tableLocals = {}
	self.tableKinds = {}
	self.blockOwners = {}
	self.localUses = {}
	self.regCaptured = {}
	self.activeLocals = 0
	self.freeLocalRegs = {}
	self.argCount = 0
	self.regTop = 0
	self.stackSize = 0
	self.loops = {}
	self.loopJumps = {}
	self.hasLoops = false
	self.hasMultiRet = false
	self.setfenvUsed = false
	self.getfenvUsed = false
	for Name, Value in cpairs(Options.mutableGlobals or {}) do
		self.globals[ctype(Name) == "string" and Name or Value] = "Mutable"
	end
	return self
end

function Compiler:GetVar(Local)
	local Value = self.variables[Local]
	if not Value then
		Value = { written = false, constant = false }
		self.variables[Local] = Value
	end
	return Value
end

function Compiler:TrackValues(Node)
	local Key = Node.k
	if Key == "Block" then
		local Owners = self.blockOwners
		Owners[#Owners + 1] = Node
		for _, St in Node.body do
			self:TrackValues(St)
		end
		Owners[#Owners] = nil
		return
	elseif Key == "Local" then
		local Value = self:GetVar(Node["local"])
		Value.lastUsed = Node
		if Node.upvalue then
			Value.nonLexicalUse = true
		end
		return
	elseif Key == "LocalStat" then
		local Owners = self.blockOwners
		for Index, Var in Node.vars do
			self:GetVar(Var).init = Node.values[Index]
			self:GetVar(Var).owner = Owners[#Owners]
		end
	elseif Key == "If" or Key == "IfElse" then
		if Node.conditionLocal then
			self:GetVar(Node.conditionLocal).init = Node.condition
		end
	elseif Key == "Assign" then
		for _, Value in Node.vars do
			self:AssignVar(Value)
		end
		for _, Value in Node.values do
			self:TrackValues(Value)
		end
		return
	elseif Key == "CompoundAssign" then
		self:AssignVar(Node.var)
		self:TrackValues(Node.value)
		return
	elseif Key == "LocalFunction" then
		self:GetVar(Node.name).init = Node.func
		self:GetVar(Node.name).owner = self.blockOwners[#self.blockOwners]
	elseif Key == "FunctionStat" then
		self:AssignVar(Node.name)
		self:TrackValues(Node.func)
		return
	elseif Key == "Function" then
		for _, First in Node.args do
			self:GetVar(First).init = nil
		end
	end
	ForEachChild(Node, function(Item)
		self:TrackValues(Item)
	end)
end

function Compiler:AssignVar(Value)
	if Value.k == "Local" then
		local Var = self:GetVar(Value["local"])
		Var.written = true
		Var.lastUsed = Value
		if Value.upvalue then
			Var.nonLexicalUse = true
		end
	elseif Value.k == "Global" then
		self.globals[Value.name] = "Written"
	else
		self:TrackValues(Value)
	end
end

function Compiler:ScanFenv(Node)
	if Node.k == "Global" then
		if Node.name == "getfenv" then
			self.getfenvUsed = true
		elseif Node.name == "setfenv" then
			self.setfenvUsed = true
		end
	end
	ForEachChild(Node, function(Item)
		self:ScanFenv(Item)
	end)
end

function Compiler:GlobalState(Name)
	return self.globals[Name] or "Default"
end

function Compiler:GetBuiltin(Node)
	local Key = Node.k
	if Key == "Local" then
		local Value = self.variables[Node["local"]]
		if Value and not Value.written and Value.init then
			return self:GetBuiltin(Value.init)
		end
	elseif Key == "IndexName" then
		local Expr = Node.expr
		if Expr.k == "Local" then
			local Value = self.variables[Expr["local"]]
			if Value and not Value.written and Value.init then
				local Object
				if Value.init.k == "Global" then
					Object = Value.init
				elseif Value.init.k == "Binary" and Value.init.op == "Or" and Value.init.left.k == "Global" then
					Object = Value.init.left
				end
				if Object and self:GlobalState(Object.name) == "Default" then
					return Object.name, Node.index
				end
			end
		elseif Expr.k == "Global" then
			if self:GlobalState(Expr.name) == "Default" then
				return Expr.name, Node.index
			end
		end
	elseif Key == "Global" then
		if self:GlobalState(Node.name) == "Default" then
			return nil, Node.name
		end
	end
	return nil, nil
end

function Compiler:AnalyzeBuiltins(Node)
	if Node.k == "Call" and not Node.self then
		local Object, Method = self:GetBuiltin(Node.func)
		if Method then
			local Id = BuiltinIds[Object and (Object .. "." .. Method) or Method]
			if Id == Lbf.SELECT_VARARG and not (#Node.args == 2 and Node.args[2].k == "Varargs") then
				Id = nil
			end
			if Id then
				self.builtins[Node] = Id
			end
		end
	end
	ForEachChild(Node, function(Item)
		self:AnalyzeBuiltins(Item)
	end)
end

return {
	NewCompiler = NewCompiler,
}
end)()

modules["ConstantFolding"] = (function()
local AstUtils = modules["AstUtils"]
local CompilerBase = modules["CompilerBase"]
local CompilerConstants = modules["CompilerConstants"]

local ForEachChild = AstUtils.ForEachChild
local Compiler = CompilerBase.Compiler
local Lbf = CompilerConstants.Lbf

local function Truthy(Item)
	return not (Item.t == "nil" or (Item.t == "boolean" and Item.v == false))
end

local function ConstantsEqual(First, Block)
	if First.t ~= Block.t then
		return false
	end
	if First.t == "nil" then
		return true
	end
	if First.t == "integer" then
		return First.hi == Block.hi and First.lo == Block.lo
	end
	return First.v == Block.v
end

local function FoldUnary(Op, Arg)
	if Op == "Not" then
		return { t = "boolean", v = not Truthy(Arg) }
	elseif Op == "Minus" then
		if Arg.t == "number" then
			return { t = "number", v = -Arg.v }
		end
	elseif Op == "Len" then
		if Arg.t == "string" then
			return { t = "number", v = #Arg.v }
		end
	end
	return nil
end

local function FoldBinary(Op, La, Ra)
	local Ln = Ra ~= nil and La.t == "number" and Ra.t == "number"
	if Op == "Add" then
		if Ln then
			return { t = "number", v = La.v + Ra.v }
		end
	elseif Op == "Sub" then
		if Ln then
			return { t = "number", v = La.v - Ra.v }
		end
	elseif Op == "Mul" then
		if Ln then
			return { t = "number", v = La.v * Ra.v }
		end
	elseif Op == "Div" then
		if Ln then
			return { t = "number", v = La.v / Ra.v }
		end
	elseif Op == "FloorDiv" then
		if Ln then
			return { t = "number", v = cmathfloor(La.v / Ra.v) }
		end
	elseif Op == "Mod" then
		if Ln then
			return { t = "number", v = La.v - cmathfloor(La.v / Ra.v) * Ra.v }
		end
	elseif Op == "Pow" then
		if Ln then
			return { t = "number", v = La.v ^ Ra.v }
		end
	elseif Op == "Concat" then
		if Ra and La.t == "string" and Ra.t == "string" and #La.v + #Ra.v <= 4096 then
			return { t = "string", v = La.v .. Ra.v }
		end
	elseif Op == "CompareNe" then
		if Ra then
			return { t = "boolean", v = not ConstantsEqual(La, Ra) }
		end
	elseif Op == "CompareEq" then
		if Ra then
			return { t = "boolean", v = ConstantsEqual(La, Ra) }
		end
	elseif Op == "CompareLt" then
		if Ln then
			return { t = "boolean", v = La.v < Ra.v }
		end
	elseif Op == "CompareLe" then
		if Ln then
			return { t = "boolean", v = La.v <= Ra.v }
		end
	elseif Op == "CompareGt" then
		if Ln then
			return { t = "boolean", v = La.v > Ra.v }
		end
	elseif Op == "CompareGe" then
		if Ln then
			return { t = "boolean", v = La.v >= Ra.v }
		end
	elseif Op == "And" then
		if Truthy(La) then
			return Ra
		end
		return La
	elseif Op == "Or" then
		if Truthy(La) then
			return La
		end
		return Ra
	end
	return nil
end

function Compiler:BuildTableConstantMap(Root)
	local Escaped = {}
	local function MarkEscaped(Expr)
		while true do
			local Key = Expr.k
			if Key == "Local" then
				Escaped[Expr["local"]] = true
				return
			elseif Key == "Group" or Key == "Assert" then
				Expr = Expr.expr
			elseif Key == "IfElse" then
				MarkEscaped(Expr.trueExpr)
				Expr = Expr.falseExpr
			elseif Key == "Binary" then
				if Expr.op == "And" or Expr.op == "Or" then
					MarkEscaped(Expr.left)
					Expr = Expr.right
				else
					return
				end
			else
				return
			end
		end
	end
	local function MarkEscapedTableIndex(Expr)
		if Expr.k == "IndexName" or Expr.k == "IndexExpr" then
			MarkEscaped(Expr.expr)
		end
	end
	local Noescape = {
		CompareLt = true,
		CompareLe = true,
		CompareGt = true,
		CompareGe = true,
		CompareEq = true,
		CompareNe = true,
		And = true,
		Or = true,
	}
	local function MarkEscapedBinaryOp(Lhs, Rhs, Op)
		if Noescape[Op] then
			return
		end
		MarkEscaped(Lhs)
		MarkEscaped(Rhs)
	end
	local function Walk(Node)
		local Key = Node.k
		if Key == "Call" then
			for _, First in Node.args do
				MarkEscaped(First)
			end
			if Node.self then
				MarkEscapedTableIndex(Node.func)
			end
		elseif Key == "Table" then
			for _, Item in Node.items do
				if Item.key then
					MarkEscaped(Item.key)
				end
				MarkEscaped(Item.value)
			end
		elseif Key == "Binary" then
			MarkEscapedBinaryOp(Node.left, Node.right, Node.op)
		elseif Key == "IndexExpr" then
			MarkEscaped(Node.index)
		elseif Key == "LocalStat" then
			for Index = 1, cmathmin(#Node.values, #Node.vars) do
				MarkEscaped(Node.values[Index])
			end
		elseif Key == "Assign" then
			for _, Value in Node.values do
				MarkEscaped(Value)
			end
			for _, Local in Node.vars do
				MarkEscapedTableIndex(Local)
			end
		elseif Key == "CompoundAssign" then
			MarkEscapedTableIndex(Node.var)
			MarkEscapedBinaryOp(Node.var, Node.value, Node.op)
		elseif Key == "FunctionStat" then
			MarkEscapedTableIndex(Node.name)
		elseif Key == "ForIn" then
			for _, Value in Node.values do
				MarkEscaped(Value)
			end
		elseif Key == "Return" then
			for _, Expr in Node.list do
				MarkEscaped(Expr)
			end
		end
		ForEachChild(Node, Walk)
	end
	Walk(Root)
	for Local, Var in self.variables do
		if not Var.written and Var.init and not Escaped[Local] then
			local Init = Var.init
			while Init.k == "Group" or Init.k == "Assert" do
				Init = Init.expr
			end
			if Init.k == "Table" then
				self.tableKinds[Local] = true
			end
		end
	end
end

function Compiler:Analyze(Node)
	local Key = Node.k
	local Result
	if Key == "Group" or Key == "Assert" then
		Result = self:Analyze(Node.expr)
	elseif Key == "Nil" then
		Result = { t = "nil" }
	elseif Key == "Bool" then
		Result = { t = "boolean", v = Node.value }
	elseif Key == "Num" then
		Result = { t = "number", v = Node.value }
	elseif Key == "Int" then
		Result = { t = "integer", hi = Node.hi, lo = Node.lo }
	elseif Key == "Str" then
		Result = { t = "string", v = Node.value }
	elseif Key == "Local" then
		Result = self.locstants[Node["local"]] or self.tableLocals[Node["local"]]
	elseif Key == "Call" then
		self:Analyze(Node.func)
		local Argc = {}
		local AllKnown = true
		for Index, First in Node.args do
			Argc[Index] = self:Analyze(First)
			if not Argc[Index] or Argc[Index].t == "table" then
				AllKnown = false
			end
		end
		if AllKnown and self.opt >= 2 then
			Result = self:FoldBuiltinCall(Node, Argc)
		end
	elseif Key == "IndexName" then
		local Base = self:Analyze(Node.expr)
		if Base and Base.t == "table" then
			Result = self.constantTables[Base.v][Node.index]
		end
		if
			self.opt >= 2
			and Node.expr.k == "Global"
			and Node.expr.name == "math"
			and self:GlobalState("math") == "Default"
		then
			local MathConstants = {
				pi = math.pi,
				huge = math.huge,
				e = 2.718281828459045,
				phi = 1.618033988749895,
				sqrt2 = 1.4142135623730951,
				tau = 6.283185307179586,
			}
			if MathConstants[Node.index] then
				Result = { t = "number", v = MathConstants[Node.index] }
			end
		end
	elseif Key == "IndexExpr" then
		local Base = self:Analyze(Node.expr)
		local Idx = self:Analyze(Node.index)
		if Base and Base.t == "table" and Idx and Idx.t == "string" and #Idx.v ~= 0 then
			Result = self.constantTables[Base.v][Idx.v]
		end
	elseif Key == "Function" then
		self:FoldStat(Node.body)
	elseif Key == "Table" then
		local Props, Count = {}, 0
		for _, Entry in Node.items do
			local Value = self:Analyze(Entry.value)
			if Entry.key then
				local Kind = self:Analyze(Entry.key)
				if Kind and Kind.t == "string" and Value and Value.t ~= "table" and #Kind.v ~= 0 then
					if Props[Kind.v] == nil then
						Count += 1
					end
					Props[Kind.v] = Value
				end
			end
		end
		if Count == #Node.items then
			local Tables = self.constantTables
			Tables[#Tables + 1] = Props
			Result = { t = "table", v = #Tables }
		end
	elseif Key == "Unary" then
		local Arg = self:Analyze(Node.expr)
		if Arg then
			Result = FoldUnary(Node.op, Arg)
		end
	elseif Key == "Binary" then
		local La = self:Analyze(Node.left)
		local Ra = self:Analyze(Node.right)
		if La then
			Result = FoldBinary(Node.op, La, Ra)
		end
	elseif Key == "IfElse" then
		if Node.conditionLocal then
			self:Analyze(Node.condition)
			self:Analyze(Node.trueExpr)
			self:Analyze(Node.falseExpr)
			return nil
		end
		local Cond = self:Analyze(Node.condition)
		local Tag = self:Analyze(Node.trueExpr)
		local Func = self:Analyze(Node.falseExpr)
		if Cond then
			Result = Truthy(Cond) and Tag or Func
		end
	elseif Key == "Interp" then
		local All = true
		local Parts = {}
		for Index, Expr in Node.expressions do
			local Item = self:Analyze(Expr)
			if not Item or Item.t ~= "string" then
				All = false
			end
			Parts[Index] = Item
		end
		if All then
			local Out = { Node.strings[1] }
			for Index = 1, #Parts do
				Out[#Out + 1] = Parts[Index].v
				Out[#Out + 1] = Node.strings[Index + 1]
			end
			local Str = ctableconcat(Out)
			if #Str <= 4096 then
				Result = { t = "string", v = Str }
			end
		end
	end
	if Result and Result.t == "table" then
		return Result
	end
	local Old = self.constants[Node]
	if Old ~= Result then
		local Log = self.changeLog
		if Log then
			Log[#Log + 1] = { self.constants, Node, Old }
		end
		self.constants[Node] = Result
	end
	return Result
end

function Compiler:RecordLocalConstant(Var, Item)
	local Value = self:GetVar(Var)
	if not Value.written then
		local Log = self.changeLog
		if Log then
			Log[#Log + 1] = { Value, "constant", Value.constant }
			Log[#Log + 1] = { self.locstants, Var, self.locstants[Var] }
		end
		Value.constant = Item ~= nil
		self.locstants[Var] = Item
	end
end

function Compiler:RecordTableLocal(Var, Item)
	local Value = self:GetVar(Var)
	if not Value.written then
		local Log = self.changeLog
		if Log then
			Log[#Log + 1] = { Value, "constant", Value.constant }
			Log[#Log + 1] = { self.tableLocals, Var, self.tableLocals[Var] }
		end
		Value.constant = false
		self.tableLocals[Var] = Item
	end
end

function Compiler:FoldStat(Node)
	local Key = Node.k
	if Key == "LocalStat" then
		for Index, Var in Node.vars do
			local Value = Node.values[Index]
			if Value then
				local Item = self:Analyze(Value)
				if Item and Item.t == "table" then
					if self.tableKinds[Var] then
						self:RecordTableLocal(Var, Item)
					else
						self:RecordLocalConstant(Var, nil)
					end
				else
					self:RecordLocalConstant(Var, Item)
				end
			end
		end
		local Nv, Nvars = #Node.values, #Node.vars
		if Nvars > Nv then
			local Last = Node.values[Nv]
			local MultRet = Last and (Last.k == "Call" or Last.k == "Varargs")
			if not MultRet then
				for Index = Nv + 1, Nvars do
					self:RecordLocalConstant(Node.vars[Index], { t = "nil" })
				end
			end
		else
			for Index = Nvars + 1, Nv do
				self:Analyze(Node.values[Index])
			end
		end
		return
	end
	ForEachChild(Node, function(Item)
		if
			Item.k == "Block"
			or Item.k == "If"
			or Item.k == "While"
			or Item.k == "Repeat"
			or Item.k == "Break"
			or Item.k == "Continue"
			or Item.k == "Return"
			or Item.k == "ExprStat"
			or Item.k == "LocalStat"
			or Item.k == "For"
			or Item.k == "ForIn"
			or Item.k == "Assign"
			or Item.k == "CompoundAssign"
			or Item.k == "FunctionStat"
			or Item.k == "LocalFunction"
			or Item.k == "TypeAlias"
		then
			self:FoldStat(Item)
		else
			self:Analyze(Item)
		end
	end)
end

local function GetTableHint(Expr)
	if Expr.k == "Table" then
		return Expr
	end
	if
		Expr.k == "Call"
		and not Expr.self
		and #Expr.args == 2
		and Expr.func.k == "Global"
		and Expr.func.name == "setmetatable"
	then
		if Expr.args[1].k == "Table" then
			return Expr.args[1]
		end
	end
	return nil
end

function Compiler:ShapeOf(Tbl)
	local Str = self.tableShapes[Tbl]
	if not Str then
		Str = { hashSize = 0, arraySize = 0 }
		self.tableShapes[Tbl] = Str
	end
	return Str
end

function Compiler:AssignShape(Var)
	local Key = Var.k
	if (Key ~= "IndexName" and Key ~= "IndexExpr") or Var.expr.k ~= "Local" then
		return
	end
	local Tbl = self.shapeTables[Var.expr["local"]]
	if not Tbl then
		return
	end
	if Key == "IndexName" then
		local Kind = Var.index
		self.shapeFields[Tbl] = self.shapeFields[Tbl] or {}
		if not self.shapeFields[Tbl][Kind] then
			self.shapeFields[Tbl][Kind] = true
			self:ShapeOf(Tbl).hashSize += 1
		end
	else
		local Index = Var.index
		if Index.k == "Num" then
			local Shape = self:ShapeOf(Tbl)
			if Index.value == Shape.arraySize + 1 then
				Shape.arraySize += 1
			end
		elseif Index.k == "Local" then
			local Bound = self.shapeLoops[Index["local"]]
			if Bound then
				local Shape = self:ShapeOf(Tbl)
				if Shape.arraySize == 0 then
					Shape.arraySize = Bound
				end
			end
		end
	end
end

function Compiler:PredictShapes(Node)
	local Key = Node.k
	if Key == "LocalStat" then
		if #Node.vars == 1 and #Node.values == 1 then
			local Tbl = GetTableHint(Node.values[1])
			if Tbl and #Tbl.items == 0 then
				self.shapeTables[Node.vars[1]] = Tbl
			end
		end
	elseif Key == "Assign" then
		for _, Value in Node.vars do
			self:AssignShape(Value)
		end
		for _, Value in Node.values do
			self:PredictShapes(Value)
		end
		return
	elseif Key == "FunctionStat" then
		self:AssignShape(Node.name)
		self:PredictShapes(Node.func)
		return
	elseif Key == "For" then
		local From, To = Node.from, Node.to
		if
			From.k == "Num"
			and To.k == "Num"
			and From.value == 1
			and To.value >= 1
			and To.value <= 16
			and not Node.step
		then
			self.shapeLoops[Node.var] = To.value
		end
	end
	ForEachChild(Node, function(Item)
		self:PredictShapes(Item)
	end)
end

local Fold = {}
local KRadDeg = math.pi / 180.0

local function Trunc(Value)
	return Value >= 0 and cmathfloor(Value) or cmathceil(Value)
end

local function B32(Value)
	if Value ~= Value then
		return 0
	end
	return Trunc(Value) % 4294967296
end

local function Toint(Value)
	if Value ~= Value then
		return 0
	end
	local Tag = Trunc(Value)
	return ((Tag + 2147483648) % 4294967296) - 2147483648
end

local function Num(Item)
	return Item.t == "number"
end

local function Cnum(Value)
	return { t = "number", v = Value }
end

local function Cbool(Value)
	return { t = "boolean", v = Value }
end

local function Cstr(Value)
	return { t = "string", v = Value }
end

local function Reg3(Name, Func)
	local Id = Lbf[Name]
	if Id then
		Fold[Id] = Func
	end
end

local function Unary2(Name, Func)
	Reg3(Name, function(First)
		if #First == 1 and Num(First[1]) then
			return Cnum(Func(First[1].v))
		end
	end)
end

local function Binary(Name, Func)
	Reg3(Name, function(First)
		if #First == 2 and Num(First[1]) and Num(First[2]) then
			return Cnum(Func(First[1].v, First[2].v))
		end
	end)
end

Unary2("MATH_ABS", math.abs)
Unary2("MATH_ACOS", math.acos)
Unary2("MATH_ASIN", math.asin)
Binary("MATH_ATAN2", math.atan2)
Unary2("MATH_ATAN", math.atan)
Unary2("MATH_CEIL", math.ceil)
Unary2("MATH_COSH", math.cosh)
Unary2("MATH_COS", math.cos)

Unary2("MATH_DEG", function(Node)
	return Node / KRadDeg
end)

Unary2("MATH_EXP", math.exp)
Unary2("MATH_FLOOR", math.floor)
Binary("MATH_FMOD", math.fmod)

Binary("MATH_LDEXP", function(Node, Expr)
	return cmathldexp(Node, Toint(Expr))
end)

Unary2("MATH_LOG10", math.log10)

Reg3("MATH_LOG", function(First)
	if #First == 1 and Num(First[1]) then
		return Cnum(cmathlog(First[1].v))
	elseif #First == 2 and Num(First[1]) and Num(First[2]) then
		local Node, Base = First[1].v, First[2].v
		if Base == 2.0 then
			return Cnum(cmathlog(Node, 2))
		elseif Base == 10.0 then
			return Cnum(cmathlog10(Node))
		end
		return Cnum(cmathlog(Node) / cmathlog(Base))
	end
end)

Reg3("MATH_MAX", function(First)
	if #First >= 1 and Num(First[1]) then
		local Reg = First[1].v
		for Index = 2, #First do
			if not Num(First[Index]) then
				return nil
			end
			local Node = First[Index].v
			Reg = (Node > Reg) and Node or Reg
		end
		return Cnum(Reg)
	end
end)

Reg3("MATH_MIN", function(First)
	if #First >= 1 and Num(First[1]) then
		local Reg = First[1].v
		for Index = 2, #First do
			if not Num(First[Index]) then
				return nil
			end
			local Node = First[Index].v
			Reg = (Node < Reg) and Node or Reg
		end
		return Cnum(Reg)
	end
end)

Binary("MATH_POW", function(Node, Peer)
	return Node ^ Peer
end)

Unary2("MATH_RAD", function(Node)
	return Node * KRadDeg
end)

Unary2("MATH_SINH", math.sinh)
Unary2("MATH_SIN", math.sin)
Unary2("MATH_SQRT", math.sqrt)
Unary2("MATH_TANH", math.tanh)
Unary2("MATH_TAN", math.tan)

local function ShiftOp(Name, Func)
	Reg3(Name, function(First)
		if #First == 2 and Num(First[1]) and Num(First[2]) then
			local Upval, Str = B32(First[1].v), Toint(First[2].v)
			if Str >= 0 and Str < 32 then
				return Cnum(Func(Upval, Str))
			end
		end
	end)
end

ShiftOp("BIT32_ARSHIFT", function(Upval, Str)
	return cbit32arshift(Upval, Str)
end)

ShiftOp("BIT32_LSHIFT", function(Upval, Str)
	return cbit32lshift(Upval, Str)
end)

ShiftOp("BIT32_RSHIFT", function(Upval, Str)
	return cbit32rshift(Upval, Str)
end)

local function VariadicBit(Name, Op, AsBool)
	Reg3(Name, function(First)
		if #First >= 1 and Num(First[1]) then
			local Reg = B32(First[1].v)
			for Index = 2, #First do
				if not Num(First[Index]) then
					return nil
				end
				Reg = Op(Reg, B32(First[Index].v))
			end
			if AsBool then
				return Cbool(Reg ~= 0)
			end
			return Cnum(Reg)
		end
	end)
end

VariadicBit("BIT32_BAND", bit32.band)
VariadicBit("BIT32_BOR", bit32.bor)
VariadicBit("BIT32_BXOR", bit32.bxor)
VariadicBit("BIT32_BTEST", bit32.band, true)

Reg3("BIT32_BNOT", function(First)
	if #First == 1 and Num(First[1]) then
		return Cnum(cbit32bnot(B32(First[1].v)))
	end
end)

Reg3("BIT32_EXTRACT", function(First)
	if #First >= 2 and Num(First[1]) and Num(First[2]) and (#First == 2 or Num(First[3])) then
		local Upval, Func = B32(First[1].v), Toint(First[2].v)
		local Word = #First == 2 and 1 or Toint(First[3].v)
		if Func >= 0 and Word > 0 and Func + Word <= 32 then
			local Mark = cbit32bnot(cbit32lshift(0xfffffffe, Word - 1))
			return Cnum(cbit32band(cbit32rshift(Upval, Func), Mark))
		end
	end
end)

Reg3("BIT32_LROTATE", function(First)
	if #First == 2 and Num(First[1]) and Num(First[2]) then
		local Upval, Str = B32(First[1].v), Toint(First[2].v)
		return Cnum(cbit32bor(cbit32lshift(Upval, Str % 32), cbit32rshift(Upval, (32 - Str) % 32)))
	end
end)

Reg3("BIT32_RROTATE", function(First)
	if #First == 2 and Num(First[1]) and Num(First[2]) then
		local Upval, Str = B32(First[1].v), Toint(First[2].v)
		return Cnum(cbit32bor(cbit32rshift(Upval, Str % 32), cbit32lshift(Upval, (32 - Str) % 32)))
	end
end)

Reg3("BIT32_REPLACE", function(First)
	if #First >= 3 and Num(First[1]) and Num(First[2]) and Num(First[3]) and (#First == 3 or Num(First[4])) then
		local Count, Value, Func = B32(First[1].v), B32(First[2].v), Toint(First[3].v)
		local Word = #First == 3 and 1 or Toint(First[4].v)
		if Func >= 0 and Word > 0 and Func + Word <= 32 then
			local Mark = cbit32bnot(cbit32lshift(0xfffffffe, Word - 1))
			return Cnum(
				cbit32bor(
					cbit32band(Count, cbit32bnot(cbit32lshift(Mark, Func))),
					cbit32lshift(cbit32band(Value, Mark), Func)
				)
			)
		end
	end
end)

local function TypeName(First)
	if #First == 1 then
		return Cstr(First[1].t)
	end
end

Reg3("TYPE", TypeName)
Reg3("TYPEOF", TypeName)

Reg3("STRING_BYTE", function(First)
	if #First == 1 and First[1].t == "string" then
		if #First[1].v > 0 then
			return Cnum(cstringbyte(First[1].v, 1))
		end
	elseif #First == 2 and First[1].t == "string" and Num(First[2]) then
		local Index = Toint(First[2].v)
		if Index > 0 and Index <= #First[1].v then
			return Cnum(cstringbyte(First[1].v, Index))
		end
	end
end)

Reg3("STRING_CHAR", function(First)
	if #First < 128 then
		local Out = ctablecreate(#First)
		for Index, Item in First do
			if not Num(Item) then
				return nil
			end
			local Ch = Toint(Item.v)
			if Ch < 0 or Ch > 255 then
				return nil
			end
			Out[Index] = cstringchar(Ch)
		end
		return Cstr(ctableconcat(Out))
	end
end)

Reg3("STRING_LEN", function(First)
	if #First == 1 and First[1].t == "string" then
		return Cnum(#First[1].v)
	end
end)

Reg3("STRING_SUB", function(First)
	if #First >= 2 and First[1].t == "string" and Num(First[2]) then
		if #First >= 3 and not Num(First[3]) then
			return nil
		end
		local Str = First[1].v
		local Len = #Str
		local First2 = Toint(First[2].v)
		local Last = #First >= 3 and Toint(First[3].v) or Len
		if First2 < 0 then
			First2 += Len + 1
		end
		if Last < 0 then
			Last += Len + 1
		end
		if Last < 1 then
			return Cstr("")
		end
		First2 = First2 < 1 and 1 or First2
		Last = Last > Len and Len or Last
		if First2 <= Last then
			return Cstr(cstringsub(Str, First2, Last))
		end
		return Cstr("")
	end
end)

Reg3("MATH_CLAMP", function(First)
	if #First == 3 and Num(First[1]) and Num(First[2]) and Num(First[3]) then
		local Lo, Hi = First[2].v, First[3].v
		if Lo <= Hi then
			local Value = First[1].v
			Value = Value < Lo and Lo or Value
			Value = Value > Hi and Hi or Value
			return Cnum(Value)
		end
	end
end)

Unary2("MATH_SIGN", function(Value)
	return Value > 0 and 1 or (Value < 0 and -1 or 0)
end)

Unary2("MATH_ROUND", function(Node)
	if Node ~= Node or Node == math.huge or Node == -math.huge then
		return Node
	end
	return Node >= 0 and cmathfloor(Node + 0.5) or cmathceil(Node - 0.5)
end)

Reg3("MATH_LERP", function(First)
	if #First == 3 and Num(First[1]) and Num(First[2]) and Num(First[3]) then
		local Node, Peer, Tag = First[1].v, First[2].v, First[3].v
		return Cnum((Tag == 1.0) and Peer or Node + (Peer - Node) * Tag)
	end
end)

local function Predicate(Name, Func)
	Reg3(Name, function(First)
		if #First == 1 and Num(First[1]) then
			return Cbool(Func(First[1].v))
		end
	end)
end

Predicate("MATH_ISNAN", function(Node)
	return Node ~= Node
end)

Predicate("MATH_ISINF", function(Node)
	return Node == math.huge or Node == -math.huge
end)

Predicate("MATH_ISFINITE", function(Node)
	return Node == Node and Node ~= math.huge and Node ~= -math.huge
end)

function Compiler:FoldBuiltinCall(Node, Args)
	local Id = self.builtins[Node]
	local Func = Id and Fold[Id]
	if Func then
		return Func(Args)
	end
	return nil
end

return {
	Fold = Fold,
	Truthy = Truthy,
}
end)()

modules["CostModel"] = (function()
local CompilerBase = modules["CompilerBase"]
local CompilerConstants = modules["CompilerConstants"]
local ConstantFolding = modules["ConstantFolding"]

local Compiler = CompilerBase.Compiler
local Lbf = CompilerConstants.Lbf
local Fold = ConstantFolding.Fold

function Compiler:ModelCost(Node, Varc)
	local Key = Node.k
	if Key == "Nil" or Key == "Bool" or Key == "Num" or Key == "Str" or Key == "Int" then
		return 0, true
	elseif Key == "Local" then
		return 0, Varc[Node["local"]] == true or self.locstants[Node["local"]] ~= nil
	elseif Key == "Global" then
		return 1, false
	elseif Key == "Varargs" then
		return 3, false
	elseif Key == "Group" or Key == "Assert" then
		return self:ModelCost(Node.expr, Varc)
	elseif Key == "Unary" then
		local Item, Isc = self:ModelCost(Node.expr, Varc)
		if Isc then
			return 0, true
		end
		return Item + 1, false
	elseif Key == "Binary" then
		local Local, Lc = self:ModelCost(Node.left, Varc)
		local Reg, Rc = self:ModelCost(Node.right, Varc)
		if Lc and Rc then
			return 0, true
		end
		return Local + Reg + 1, false
	elseif Key == "IndexName" then
		local Item = self:ModelCost(Node.expr, Varc)
		return Item + 1, false
	elseif Key == "IndexExpr" then
		local First = self:ModelCost(Node.expr, Varc)
		local Block = self:ModelCost(Node.index, Varc)
		return First + Block + 1, false
	elseif Key == "Call" then
		local Total, Allc = 3, true
		Total += self:ModelCost(Node.func, Varc)
		local Bf = self.builtins[Node]
		for _, First in Node.args do
			local Item, Isc = self:ModelCost(First, Varc)
			Total += Item
			if not Isc then
				Allc = false
			end
		end
		if Bf and Allc and Fold[Bf] then
			return 0, true
		end
		return Total, false
	elseif Key == "Function" then
		return 10, false
	elseif Key == "Table" then
		local Total = 2
		for _, Entry in Node.items do
			if Entry.key then
				Total += self:ModelCost(Entry.key, Varc)
			end
			Total += self:ModelCost(Entry.value, Varc) + 1
		end
		return Total, false
	elseif Key == "IfElse" then
		local C1 = self:ModelCost(Node.condition, Varc)
		local C2 = self:ModelCost(Node.trueExpr, Varc)
		local C3 = self:ModelCost(Node.falseExpr, Varc)
		return C1 + C2 + C3 + 2, false
	elseif Key == "Interp" then
		local Total = 3
		for _, Expr in Node.expressions do
			Total += self:ModelCost(Expr, Varc)
		end
		return Total, false
	end
	local Total = 0
	if Key == "Block" then
		for _, St in Node.body do
			Total += self:ModelCost(St, Varc)
		end
		return Total, false
	elseif Key == "If" then
		return 2
			+ self:ModelCost(Node.condition, Varc)
			+ self:ModelCost(Node.thenbody, Varc)
			+ (Node.elsebody and self:ModelCost(Node.elsebody, Varc) or 0),
			false
	elseif Key == "While" or Key == "Repeat" then
		return 5 + self:ModelCost(Node.condition, Varc) + self:ModelCost(Node.body, Varc) * 5, false
	elseif Key == "For" then
		return 5 + self:ModelCost(Node.body, Varc) * 5, false
	elseif Key == "ForIn" then
		for _, Expr in Node.values do
			Total += self:ModelCost(Expr, Varc)
		end
		return 5 + Total + self:ModelCost(Node.body, Varc) * 5, false
	elseif Key == "Return" then
		for _, Expr in Node.list do
			Total += self:ModelCost(Expr, Varc)
		end
		return 1 + Total, false
	elseif Key == "ExprStat" then
		return self:ModelCost(Node.expr, Varc), false
	elseif Key == "LocalStat" then
		for _, Expr in Node.values do
			Total += self:ModelCost(Expr, Varc)
		end
		return #Node.vars + Total, false
	elseif Key == "Assign" then
		for _, Expr in Node.vars do
			Total += self:ModelCost(Expr, Varc)
		end
		for _, Expr in Node.values do
			Total += self:ModelCost(Expr, Varc)
		end
		return 1 + Total, false
	elseif Key == "CompoundAssign" then
		return 1 + self:ModelCost(Node.var, Varc) + self:ModelCost(Node.value, Varc), false
	elseif Key == "FunctionStat" then
		return 2 + self:ModelCost(Node.name, Varc) + 10, false
	elseif Key == "LocalFunction" then
		return 10, false
	elseif Key == "Break" or Key == "Continue" then
		return 1, false
	end
	return 0, false
end

local CostLiteral = { true, true, true, true, true, true, true, true }

local function CostMake(Item, Mask)
	return { model = { Item < 127 and Item or 127, 0, 0, 0, 0, 0, 0, 0 }, constant = Mask }
end

local function CostAddModels(First, Block)
	local Reg = {}
	for Index = 1, 8 do
		local Value = First[Index] + Block[Index]
		Reg[Index] = Value > 127 and 127 or Value
	end
	return Reg
end

local function CostMulModel(First, Count)
	local Bs = Count < 127 and Count or 127
	local Reg = {}
	for Index = 1, 8 do
		local Value = First[Index] * Bs
		Reg[Index] = Value > 127 and 127 or Value
	end
	return Reg
end

local function MaskAny(Mark)
	if not Mark then
		return false
	end
	for Index = 1, 8 do
		if Mark[Index] then
			return true
		end
	end
	return false
end

local function MaskAll(Mark)
	if not Mark then
		return false
	end
	for Index = 1, 8 do
		if not Mark[Index] then
			return false
		end
	end
	return true
end

local function CostIsZero(Item)
	for Index = 1, 8 do
		if Item.model[Index] ~= 0 then
			return false
		end
	end
	return true
end

local function CostAdd(First, Block)
	return { model = CostAddModels(First.model, Block.model), constant = nil }
end

local function CostFold(Node, Peer)
	local Newmodel = CostAddModels(Node.model, Peer.model)
	local Newconstant = {}
	for Index = 1, 8 do
		Newconstant[Index] = (Node.constant and Node.constant[Index] or false)
			and (Peer.constant and Peer.constant[Index] or false)
	end
	local Extra = { 0, 0, 0, 0, 0, 0, 0, 0 }
	if not MaskAll(Newconstant) then
		Extra[1] = 1
		for Index = 2, 8 do
			if Newconstant[Index] then
				Extra[Index] = 1
			end
		end
	end
	return { model = CostAddModels(Newmodel, Extra), constant = Newconstant }
end

local function CostTripCount(From, To, Step)
	local function Ok(Value)
		return Value >= -32767 and Value <= 32767 and Value == cmathfloor(Value)
	end
	if not (Ok(From) and Ok(To) and Ok(Step)) or Step == 0 then
		return -1
	end
	if (Step < 0 and To > From) or (Step > 0 and To < From) then
		return 0
	end
	return cmathfloor((To - From) / Step) + 1
end

function Compiler:ModelCostPacked(Body, Args)
	local Vars, Result = {}, CostMake(0)
	for Index = 1, #Args do
		if Index > 7 then
			break
		end
		local Mask = {}
		for Other = 1, 8 do
			Mask[Other] = (Other == Index + 1)
		end
		Vars[Args[Index]] = Mask
	end
	local VisitStat
	local function Model(Node)
		if self.constants[Node] ~= nil then
			return CostMake(0, CostLiteral)
		end
		local Key = Node.k
		if Key == "Group" or Key == "Assert" then
			return Model(Node.expr)
		elseif Key == "Nil" or Key == "Bool" or Key == "Num" or Key == "Str" or Key == "Int" then
			return CostMake(0, CostLiteral)
		elseif Key == "Local" then
			return CostMake(0, Vars[Node["local"]])
		elseif Key == "Global" then
			return CostMake(1)
		elseif Key == "Varargs" then
			return CostMake(3)
		elseif Key == "Call" then
			local Bfid = self.builtins[Node]
			local Builtin = Bfid ~= nil and Bfid ~= 0
			local BuiltinShort = Builtin and #Node.args <= 3
			local Cost = CostMake(Builtin and 2 or 3)
			if not Builtin then
				Cost = CostAdd(Cost, Model(Node.func))
			end
			for _, First in Node.args do
				local Ac = Model(First)
				Cost = CostAdd(Cost, (CostIsZero(Ac) and not BuiltinShort) and CostMake(1) or Ac)
			end
			return Cost
		elseif Key == "IndexName" then
			return CostAdd(Model(Node.expr), CostMake(1))
		elseif Key == "IndexExpr" then
			return CostAdd(CostAdd(Model(Node.expr), Model(Node.index)), CostMake(1))
		elseif Key == "Function" then
			return CostMake(10)
		elseif Key == "Table" then
			local Cost = CostMake(10)
			for _, Entry in Node.items do
				if Entry.key then
					Cost = CostAdd(Cost, Model(Entry.key))
				end
				Cost = CostAdd(Cost, Model(Entry.value))
				Cost = CostAdd(Cost, CostMake(1))
			end
			return Cost
		elseif Key == "Unary" then
			return CostFold(Model(Node.expr), CostMake(0, CostLiteral))
		elseif Key == "Binary" then
			return CostFold(Model(Node.left), Model(Node.right))
		elseif Key == "IfElse" then
			local Cond = Model(Node.condition)
			return CostAdd(CostAdd(CostAdd(Cond, Model(Node.trueExpr)), Model(Node.falseExpr)), CostMake(2))
		elseif Key == "Interp" then
			local Cost = CostMake(3)
			for _, Expr in Node.expressions do
				Cost = CostAdd(Cost, Model(Expr))
			end
			return Cost
		end
		return CostMake(0)
	end
	local function Assign(Expr)
		if Expr.k == "Local" and Vars[Expr["local"]] then
			Vars[Expr["local"]] = nil
		end
	end
	local function Loop(Blk, IterCost, Factor)
		local Before = Result
		Result = CostMake(0)
		VisitStat(Blk)
		Result = CostAdd(Before, { model = CostMulModel(CostAddModels(Result.model, IterCost.model), Factor) })
	end
	local function AddResult(Item)
		Result = CostAdd(Result, Item)
	end
	function VisitStat(Node)
		local Key = Node.k
		if Key == "Block" then
			for _, St in Node.body do
				VisitStat(St)
				if self:AlwaysTerminates(St) then
					break
				end
			end
		elseif Key == "If" then
			if self:IsConstantFalse(Node.condition) then
				if Node.elsebody then
					VisitStat(Node.elsebody)
				end
				return
			end
			if self:IsConstantTrue(Node.condition) then
				VisitStat(Node.thenbody)
				return
			end
			AddResult(CostMake(1 + ((Node.elsebody and Node.elsebody.k ~= "If") and 1 or 0)))
			AddResult(Model(Node.condition))
			VisitStat(Node.thenbody)
			if Node.elsebody then
				VisitStat(Node.elsebody)
			end
		elseif Key == "For" then
			AddResult(Model(Node.from))
			AddResult(Model(Node.to))
			if Node.step then
				AddResult(Model(Node.step))
			end
			local Trip = -1
			local function ConstNum(Expr)
				local Item = self.constants[Expr]
				if Item and Item.t == "number" then
					return Item.v
				end
				return nil
			end
			local From, To = ConstNum(Node.from), ConstNum(Node.to)
			local Step = 1
			if Node.step then
				Step = ConstNum(Node.step)
			end
			if From and To and Step then
				Trip = CostTripCount(From, To, Step)
			end
			Loop(Node.body, CostMake(1), Trip < 0 and 3 or Trip)
		elseif Key == "ForIn" then
			for _, Value in Node.values do
				AddResult(Model(Value))
			end
			Loop(Node.body, CostMake(1), 3)
		elseif Key == "While" then
			Loop(Node.body, Model(Node.condition), 3)
		elseif Key == "Repeat" then
			Loop(Node.body, Model(Node.condition), 3)
		elseif Key == "LocalStat" then
			for Index, Value in Node.values do
				local Arg = Model(Value)
				if MaskAny(Arg.constant) and Index <= #Node.vars then
					Vars[Node.vars[Index]] = Arg.constant
				end
				AddResult(Arg)
			end
		elseif Key == "Assign" then
			for _, Value in Node.vars do
				Assign(Value)
			end
			for Index = 1, cmathmax(#Node.vars, #Node.values) do
				local Ac = CostMake(0)
				if Index <= #Node.vars then
					Ac = CostAdd(Ac, Model(Node.vars[Index]))
				end
				if Index <= #Node.values then
					Ac = CostAdd(Ac, Model(Node.values[Index]))
				end
				AddResult(CostIsZero(Ac) and CostMake(1) or Ac)
			end
		elseif Key == "CompoundAssign" then
			Assign(Node.var)
			AddResult(CostMake(Node.var.k == "Local" and 1 or 2))
			AddResult(Model(Node.var))
			AddResult(Model(Node.value))
		elseif Key == "Break" or Key == "Continue" then
			AddResult(CostMake(1))
		elseif Key == "Return" then
			for _, Expr in Node.list do
				AddResult(Model(Expr))
			end
		elseif Key == "ExprStat" then
			AddResult(Model(Node.expr))
		elseif Key == "FunctionStat" then
			AddResult(Model(Node.name))
			AddResult(CostMake(10))
		elseif Key == "LocalFunction" then
			AddResult(CostMake(10))
		end
	end
	VisitStat(Body)
	local Mark = Result.model
	local Lanes = ctableclone(Mark)
	local Lo = Mark[1] + Mark[2] * 256 + Mark[3] * 65536 + Mark[4] * 16777216
	local Hi = Mark[5] + Mark[6] * 256 + Mark[7] * 65536 + Mark[8] * 16777216

	local Out = {}
	repeat
		local Group = Lo % 128
		Lo = (Lo - Group) / 128 + (Hi % 128) * 33554432
		Hi = (Hi - Hi % 128) / 128
		local More = Lo > 0 or Hi > 0
		Out[#Out + 1] = cstringchar(More and Group + 128 or Group)
	until not More
	return ctableconcat(Out), Lanes
end

local function ComputeCost(Lanes, VarsConst, VarCount)
	local Cost = Lanes[1]
	if Cost == 127 then
		return Cost
	end
	for Index = 1, cmathmin(VarCount, 7) do
		if VarsConst and VarsConst[Index] then
			Cost -= Lanes[Index + 1]
		end
	end
	return Cost
end

function Compiler:UndoLog(Log)
	for Index = #Log, 1, -1 do
		local Expr = Log[Index]
		Expr[1][Expr[2]] = Expr[3]
	end
end

function Compiler:GetFunctionExpr(Node)
	local Key = Node.k
	if Key == "Local" then
		local Value = self.variables[Node["local"]]
		if not Value or Value.written or not Value.init then
			return nil
		end
		return self:GetFunctionExpr(Value.init)
	elseif Key == "Group" or Key == "Assert" then
		return self:GetFunctionExpr(Node.expr)
	elseif Key == "Function" then
		return Node
	end
	return nil
end

local BuiltinInfo = {}

local Info = {
	ASSERT = { -1, -1, false },
	MATH_ABS = { 1, 1, true },
	MATH_ACOS = { 1, 1, true },
	MATH_ASIN = { 1, 1, true },
	MATH_ATAN2 = { 2, 1, true },
	MATH_ATAN = { 1, 1, true },
	MATH_CEIL = { 1, 1, true },
	MATH_COSH = { 1, 1, true },
	MATH_COS = { 1, 1, true },
	MATH_DEG = { 1, 1, true },
	MATH_EXP = { 1, 1, true },
	MATH_FLOOR = { 1, 1, true },
	MATH_FMOD = { 2, 1, true },
	MATH_FREXP = { 1, 2, true },
	MATH_LDEXP = { 2, 1, true },
	MATH_LOG10 = { 1, 1, true },
	MATH_LOG = { -1, 1, false },
	MATH_MAX = { -1, 1, false },
	MATH_MIN = { -1, 1, false },
	MATH_MODF = { 1, 2, true },
	MATH_POW = { 2, 1, true },
	MATH_RAD = { 1, 1, true },
	MATH_SINH = { 1, 1, true },
	MATH_SIN = { 1, 1, true },
	MATH_SQRT = { 1, 1, true },
	MATH_TANH = { 1, 1, true },
	MATH_TAN = { 1, 1, true },
	BIT32_ARSHIFT = { 2, 1, true },
	BIT32_BAND = { -1, 1, false },
	BIT32_BNOT = { 1, 1, true },
	BIT32_BOR = { -1, 1, false },
	BIT32_BXOR = { -1, 1, false },
	BIT32_BTEST = { -1, 1, false },
	BIT32_EXTRACT = { -1, 1, false },
	BIT32_LROTATE = { 2, 1, true },
	BIT32_LSHIFT = { 2, 1, true },
	BIT32_REPLACE = { -1, 1, false },
	BIT32_RROTATE = { 2, 1, true },
	BIT32_RSHIFT = { 2, 1, true },
	TYPE = { 1, 1, false },
	STRING_BYTE = { -1, -1, false },
	STRING_CHAR = { -1, 1, false },
	STRING_LEN = { 1, 1, true },
	TYPEOF = { 1, 1, false },
	STRING_SUB = { -1, 1, false },
	MATH_CLAMP = { 3, 1, true },
	MATH_SIGN = { 1, 1, true },
	MATH_ROUND = { 1, 1, true },
	RAWSET = { 3, 1, false },
	RAWGET = { 2, 1, false },
	RAWEQUAL = { 2, 1, false },
	TABLE_INSERT = { -1, 0, false },
	TABLE_UNPACK = { -1, -1, false },
	TABLE_CREATE = { -1, 1, false },
	TABLE_CLEAR = { 1, 0, false },
	VECTOR = { -1, 1, false },
	BIT32_COUNTLZ = { 1, 1, true },
	BIT32_COUNTRZ = { 1, 1, true },
	SELECT_VARARG = { -1, -1, false },
	RAWLEN = { 1, 1, true },
	BIT32_EXTRACTK = { 3, 1, true },
	GETMETATABLE = { 1, 1, false },
	SETMETATABLE = { 2, 1, false },
	TONUMBER = { -1, 1, false },
	TOSTRING = { 1, 1, false },
	BIT32_BYTESWAP = { 1, 1, true },
	BUFFER_READI8 = { 2, 1, true },
	BUFFER_READU8 = { 2, 1, true },
	BUFFER_READI16 = { 2, 1, true },
	BUFFER_READU16 = { 2, 1, true },
	BUFFER_READI32 = { 2, 1, true },
	BUFFER_READU32 = { 2, 1, true },
	BUFFER_READF32 = { 2, 1, true },
	BUFFER_READF64 = { 2, 1, true },
	BUFFER_WRITEU8 = { 3, 0, true },
	BUFFER_WRITEU16 = { 3, 0, true },
	BUFFER_WRITEU32 = { 3, 0, true },
	BUFFER_WRITEF32 = { 3, 0, true },
	BUFFER_WRITEF64 = { 3, 0, true },
	BUFFER_READVECTORF32X2 = { 2, 1, true },
	BUFFER_READVECTORF32X3 = { 2, 1, true },
	BUFFER_READVECTORF32X4 = { 2, 1, true },
	BUFFER_WRITEVECTORF32X2 = { 3, 0, true },
	BUFFER_WRITEVECTORF32X3 = { 3, 0, true },
	BUFFER_WRITEVECTORF32X4 = { 3, 0, true },
	VECTOR_MAGNITUDE = { 1, 1, true },
	VECTOR_NORMALIZE = { 1, 1, true },
	VECTOR_CROSS = { 2, 1, true },
	VECTOR_DOT = { 2, 1, true },
	VECTOR_FLOOR = { 1, 1, true },
	VECTOR_CEIL = { 1, 1, true },
	VECTOR_ABS = { 1, 1, true },
	VECTOR_SIGN = { 1, 1, true },
	VECTOR_CLAMP = { 3, 1, true },
	VECTOR_MIN = { -1, 1, false },
	VECTOR_MAX = { -1, 1, false },
	VECTOR_LERP = { 3, 1, true },
	MATH_LERP = { 3, 1, true },
	MATH_ISNAN = { 1, 1, true },
	MATH_ISINF = { 1, 1, true },
	MATH_ISFINITE = { 1, 1, true },
}

for Name, Value in Info do
	local Id = Lbf[Name]
	if Id then
		BuiltinInfo[Id] = { params = Value[1], results = Value[2], noneSafe = Value[3] }
	end
end

local OneResult = {}

for _, Count in
	{
		"MATH_ABS",
		"MATH_ACOS",
		"MATH_ASIN",
		"MATH_ATAN2",
		"MATH_ATAN",
		"MATH_CEIL",
		"MATH_COSH",
		"MATH_COS",
		"MATH_DEG",
		"MATH_EXP",
		"MATH_FLOOR",
		"MATH_FMOD",
		"MATH_LDEXP",
		"MATH_LOG10",
		"MATH_LOG",
		"MATH_MAX",
		"MATH_MIN",
		"MATH_POW",
		"MATH_RAD",
		"MATH_SINH",
		"MATH_SIN",
		"MATH_SQRT",
		"MATH_TANH",
		"MATH_TAN",
		"BIT32_ARSHIFT",
		"BIT32_BAND",
		"BIT32_BNOT",
		"BIT32_BOR",
		"BIT32_BXOR",
		"BIT32_BTEST",
		"BIT32_EXTRACT",
		"BIT32_LROTATE",
		"BIT32_LSHIFT",
		"BIT32_REPLACE",
		"BIT32_RROTATE",
		"BIT32_RSHIFT",
		"TYPE",
		"STRING_CHAR",
		"STRING_LEN",
		"TYPEOF",
		"STRING_SUB",
		"MATH_CLAMP",
		"MATH_SIGN",
		"MATH_ROUND",
		"RAWSET",
		"RAWGET",
		"RAWEQUAL",
		"TABLE_CREATE",
		"VECTOR",
		"BIT32_COUNTLZ",
		"BIT32_COUNTRZ",
		"RAWLEN",
		"BIT32_EXTRACTK",
		"GETMETATABLE",
		"SETMETATABLE",
		"TONUMBER",
		"TOSTRING",
		"BIT32_BYTESWAP",
		"BUFFER_READI8",
		"BUFFER_READU8",
		"BUFFER_READI16",
		"BUFFER_READU16",
		"BUFFER_READI32",
		"BUFFER_READU32",
		"BUFFER_READF32",
		"BUFFER_READF64",
		"BUFFER_READVECTORF32X2",
		"BUFFER_READVECTORF32X3",
		"BUFFER_READVECTORF32X4",
		"VECTOR_MAGNITUDE",
		"VECTOR_NORMALIZE",
		"VECTOR_CROSS",
		"VECTOR_DOT",
		"VECTOR_FLOOR",
		"VECTOR_CEIL",
		"VECTOR_ABS",
		"VECTOR_SIGN",
		"VECTOR_CLAMP",
		"VECTOR_MIN",
		"VECTOR_MAX",
		"VECTOR_LERP",
		"MATH_LERP",
		"MATH_ISNAN",
		"MATH_ISINF",
		"MATH_ISFINITE",
	}
do
	local Id = Lbf[Count]
	if Id then
		OneResult[Id] = true
	end
end

local function Unwrap(Node)
	while Node.k == "Group" or Node.k == "Assert" do
		Node = Node.expr
	end
	return Node
end

local Arith = { Add = "ADD", Sub = "SUB", Mul = "MUL", Div = "DIV", FloorDiv = "IDIV", Mod = "MOD", Pow = "POW" }

local Arithk =
	{ Add = "ADDK", Sub = "SUBK", Mul = "MULK", Div = "DIVK", FloorDiv = "IDIVK", Mod = "MODK", Pow = "POWK" }

local Iscompare =
	{ CompareNe = true, CompareEq = true, CompareLt = true, CompareLe = true, CompareGt = true, CompareGe = true }

return {
	Arith = Arith,
	Arithk = Arithk,
	BuiltinInfo = BuiltinInfo,
	ComputeCost = ComputeCost,
	Iscompare = Iscompare,
	OneResult = OneResult,
	Unwrap = Unwrap,
}
end)()

modules["Registers"] = (function()
local AstUtils = modules["AstUtils"]
local CompilerBase = modules["CompilerBase"]
local CompilerConstants = modules["CompilerConstants"]
local ConstantFolding = modules["ConstantFolding"]
local CostModel = modules["CostModel"]

local Raise = AstUtils.Raise
local Compiler = CompilerBase.Compiler
local Op = CompilerConstants.Op
local Truthy = ConstantFolding.Truthy
local OneResult = CostModel.OneResult
local Unwrap = CostModel.Unwrap

function Compiler:AllocReg(Node, Count)
	local Top = self.regTop
	if Top + Count > 255 then
		Raise(Node.line, "Out of registers when trying to allocate %d registers: exceeded limit %d", Count, 255)
	end
	self.regTop = Top + Count
	if self.regTop > self.stackSize then
		self.stackSize = self.regTop
	end
	return Top
end

function Compiler:SetDebugLine(Node)
	if self.dbg >= 1 then
		self.b:SetDebugLine(ctype(Node) == "number" and Node or Node.line)
	end
end

function Compiler:SetDebugLineEnd(Node)
	if self.dbg >= 1 then
		self.b:SetDebugLine(Node.eline)
	end
end

function Compiler:IsConstant(Node)
	return self.constants[Node] ~= nil
end

function Compiler:IsConstantTrue(Node)
	local Item = self.constants[Node]
	return Item ~= nil and Truthy(Item)
end

function Compiler:IsConstantFalse(Node)
	local Item = self.constants[Node]
	return Item ~= nil and not Truthy(Item)
end

function Compiler:GetConstantNumber(Node)
	local Item = self.constants[Node]
	if Item and Item.t == "number" then
		local Cid = self.b:AddConstantNumber(Item.v)
		if Cid < 0 then
			Raise(Node.line, "Exceeded constant limit; simplify the code to compile")
		end
		return Cid
	end
	return -1
end

function Compiler:GetConstantIndex(Node)
	local Item = self.constants[Node]
	if not Item then
		return -1
	end
	local Block = self.b
	local Cid
	if Item.t == "integer" then
		Cid = self:IntegerConst(Node, Item.hi, Item.lo)
	elseif Item.t == "nil" then
		Cid = Block:AddConstantNil()
	elseif Item.t == "boolean" then
		Cid = Block:AddConstantBoolean(Item.v)
	elseif Item.t == "number" then
		Cid = Block:AddConstantNumber(Item.v)
	else
		Cid = Block:AddConstantString(Item.v)
	end
	if Cid < 0 then
		Raise(Node.line, "Exceeded constant limit; simplify the code to compile")
	end
	return Cid
end

function Compiler:IntegerConst(Node, Hi, Lo)
	if self.version < 8 then
		Raise(Node.line, "Integer literals require bytecode version 8 or newer")
	end
	local Cid = self.b:AddConstantInteger(Hi, Lo)
	if Cid < 0 then
		Raise(Node.line, "Exceeded constant limit; simplify the code to compile")
	end
	return Cid
end

function Compiler:EmitLoadK(Target, Cid)
	if Cid < 32768 then
		self.b:EmitAD(Op.LOADK, Target, Cid)
	else
		self.b:EmitAD(Op.LOADKX, Target, 0)
		self.b:EmitAux(Cid)
	end
end

function Compiler:StringConst(Node, Str)
	local Cid = self.b:AddConstantString(Str)
	if Cid < 0 then
		Raise(Node.line, "Exceeded constant limit; simplify the code to compile")
	end
	return Cid
end

function Compiler:GetExprLocalReg(Node)
	Node = Unwrap(Node)
	if Node.k == "Local" then
		local Local = self.locals[Node["local"]]
		if Local and Local.allocated then
			return Local.reg
		end
	end
	return -1
end

function Compiler:GetUpval(Local)
	for Index, Upval in self.upvals do
		if Upval == Local then
			return Index - 1
		end
	end
	if #self.upvals >= 200 then
		Raise(Local.line, "Out of upvalue registers when trying to allocate %s: exceeded limit %d", Local.name, 200)
	end
	local Value = self.variables[Local]
	if Value and Value.written then
		local Rec = self.locals[Local]
		if not Rec then
			Rec = { allocated = false, captured = false }
			self.locals[Local] = Rec
		end
		Rec.captured = true
	end
	self.upvals[#self.upvals + 1] = Local
	return #self.upvals - 1
end

function Compiler:PushLocal(Local, Reg)
	if self.activeLocals >= 200 then
		Raise(Local.line, "Out of local registers when trying to allocate %s: exceeded limit %d", Local.name, 200)
	end
	self.localStack[#self.localStack + 1] = Local
	self.activeLocals += 1
	local Rec = self.locals[Local]
	if not Rec then
		Rec = { captured = false }
		self.locals[Local] = Rec
	end
	Rec.reg = Reg
	Rec.allocated = true
	Rec.debugpc = self.b:GetDebugPC()
	self.regCaptured[Reg] = Rec.captured
	self.localUses[Reg] = (self.localUses[Reg] or 0) + 1
end

function Compiler:RecordLocalDebugInfo(AstLocal, Rec, Endpc)
	if self.dbg >= 2 then
		self.b:PushDebugLocal(AstLocal.name, Rec.reg, Rec.debugpc, Endpc)
	end
end

function Compiler:ReleaseLocal(Rec)
	Rec.allocated = false
	self.activeLocals -= 1
	self.regCaptured[Rec.reg] = false
	local Uses = (self.localUses[Rec.reg] or 1) - 1
	self.localUses[Rec.reg] = Uses
	return Uses == 0
end

function Compiler:FindFreeLocalReg(Reg)
	local Free = self.freeLocalRegs
	for Index = 1, #Free do
		if Free[Index].reg == Reg then
			return Index
		elseif Free[Index].reg > Reg then
			break
		end
	end
	return nil
end

function Compiler:PopStatLocals(Owner, BeforeStat, Start)
	if self.opt == 0 then
		return
	end
	local St = self.localStack
	for Index = Start + 1, #St do
		local Local = St[Index]
		local Rec = self.locals[Local]
		if Rec.allocated and not Rec.reused and not Rec.captured then
			local Var = self.variables[Local]
			if Var and Var.owner == Owner and not Var.nonLexicalUse then
				local StatStart = BeforeStat.spos
				local Last = Var.lastUsed
				if StatStart and (not Last or (Last.epos and StatStart > Last.epos)) then
					if self:ReleaseLocal(Rec) then
						local Free = {
							reg = Rec.reg,
							["local"] = ctableclone(Rec),
							astLocal = Local,
							isArgument = Index <= self.argCount,
						}

						local List, Pos = self.freeLocalRegs, #self.freeLocalRegs + 1
						for Other = 1, #List do
							if List[Other].reg >= Rec.reg then
								Pos = Other
								break
							end
						end
						ctableinsert(List, Pos, Free)
						Rec.reused = true
					else
						self:RecordLocalDebugInfo(Local, Rec, self.b:GetDebugPC())
					end
				end
			end
		end
	end
end

function Compiler:TryReuseLocalReg(Local)
	if #self.freeLocalRegs == 0 or not self.variables[Local] then
		return nil
	end
	local Rec = self.locals[Local]
	if Rec and Rec.captured then
		return nil
	end
	local Free = ctableremove(self.freeLocalRegs)
	self:RecordLocalDebugInfo(Free.astLocal, Free["local"], self.b:GetDebugPC())
	return Free.reg
end

function Compiler:AreLocalsCaptured(Start)
	for Index = Start + 1, #self.localStack do
		if self.locals[self.localStack[Index]].captured then
			return true
		end
	end
	return false
end

function Compiler:CloseLocals(Start)
	local Captured = false
	local CaptureReg = 255
	for Index = Start + 1, #self.localStack do
		local Local = self.locals[self.localStack[Index]]
		if Local.captured then
			Captured = true
			if Local.reg < CaptureReg then
				CaptureReg = Local.reg
			end
		end
	end
	if Captured then
		self.b:EmitABC(Op.CLOSEUPVALS, CaptureReg, 0, 0)
	end
end

function Compiler:PopLocals(Start)
	local St = self.localStack
	for Index = Start + 1, #St do
		local Rec = self.locals[St[Index]]
		if Rec.reused then
			local Idx = self:FindFreeLocalReg(Rec.reg)
			if Idx then
				local Free = self.freeLocalRegs[Idx]
				self:RecordLocalDebugInfo(Free.astLocal, Free["local"], self.b:GetDebugPC())
				ctableremove(self.freeLocalRegs, Idx)
			end
			Rec.allocated = false
			Rec.reused = false
		elseif Rec.allocated then
			self:ReleaseLocal(Rec)
			self:RecordLocalDebugInfo(St[Index], Rec, self.b:GetDebugPC())
		end
	end
	for Index = #St, Start + 1, -1 do
		St[Index] = nil
	end
end

function Compiler:PatchJump(Node, Label, Target)
	if not self.b:PatchJumpD(Label, Target) then
		Raise(Node.line, "Exceeded jump distance limit; simplify the code to compile")
	end
end

function Compiler:PatchJumps(Node, Labels, Target)
	for _, Local in Labels do
		self:PatchJump(Node, Local, Target)
	end
end

function Compiler:PatchLoopJumps(Node, OldJumps, EndLabel, ContLabel)
	for Index = OldJumps + 1, #self.loopJumps do
		local Lj = self.loopJumps[Index]
		if Lj.type == "break" then
			self:PatchJump(Node, Lj.label, EndLabel)
		else
			self:PatchJump(Node, Lj.label, ContLabel)
		end
	end
end

function Compiler:IsExprMultRet(Node)
	if Node.k == "Call" then
		if self.opt >= 2 then
			if self.constants[Node] then
				return false
			end
			local Id = self.builtins[Node]
			if Id and OneResult[Id] then
				return false
			end
			local Func = self:GetFunctionExpr(Node.func)
			local Fi = Func and self.functions[Func]
			if Fi and Fi.returnsOne then
				return false
			end
		end
		return true
	end
	return Node.k == "Varargs"
end

return true
end)()

modules["Expressions"] = (function()
local AstUtils = modules["AstUtils"]
local CompilerBase = modules["CompilerBase"]
local CompilerConstants = modules["CompilerConstants"]
local ConstantFolding = modules["ConstantFolding"]
local CostModel = modules["CostModel"]

local Raise = AstUtils.Raise
local Compiler = CompilerBase.Compiler
local Lbf = CompilerConstants.Lbf
local Op = CompilerConstants.Op
local Truthy = ConstantFolding.Truthy
local Arith = CostModel.Arith
local Arithk = CostModel.Arithk
local BuiltinInfo = CostModel.BuiltinInfo
local Iscompare = CostModel.Iscompare

function Compiler:CompileExprConstant(Node, Item, Target)
	local Tag = Item.t
	local Block = self.b
	if Tag == "nil" then
		Block:EmitABC(Op.LOADNIL, Target, 0, 0)
	elseif Tag == "boolean" then
		Block:EmitABC(Op.LOADB, Target, Item.v and 1 or 0, 0)
	elseif Tag == "number" then
		local Data = Item.v
		if Data >= -32768 and Data <= 32767 and Data == cmathfloor(Data) and not (Data == 0 and 1 / Data < 0) then
			Block:EmitAD(Op.LOADN, Target, Data)
		else
			local Cid = Block:AddConstantNumber(Data)
			if Cid < 0 then
				Raise(Node.line, "Exceeded constant limit; simplify the code to compile")
			end
			self:EmitLoadK(Target, Cid)
		end
	elseif Tag == "integer" then
		self:EmitLoadK(Target, self:IntegerConst(Node, Item.hi, Item.lo))
	else
		self:EmitLoadK(Target, self:StringConst(Node, Item.v))
	end
end

function Compiler:CompileExprTempMultRet(Node, Target)
	if Node.k == "Call" and self.opt >= 2 and not self:IsExprMultRet(Node) then
		self:CompileExprTemp(Node, Target)
		return false
	end
	if Node.k == "Call" then
		local Rt = self.regTop
		self.regTop = Target
		self:CompileExprCall(Node, Target, 0, true, true)
		self.regTop = Rt
		return true
	elseif Node.k == "Varargs" then
		local Rt = self.regTop
		self.regTop = Target
		self:CompileExprVarargs(Node, Target, 0, true)
		self.regTop = Rt
		return true
	end
	self:CompileExprTemp(Node, Target)
	return false
end

function Compiler:CompileExprTempTop(Node, Target)
	local Rt = self.regTop
	self.regTop = Target + 1
	self:CompileExprTemp(Node, Target)
	self.regTop = Rt
end

function Compiler:CompileExprVarargs(Expr, Target, TargetCount, MultRet)
	self:SetDebugLine(Expr)
	self.b:EmitABC(Op.GETVARARGS, Target, MultRet and 0 or TargetCount + 1, 0)
end

function Compiler:CompileExprSelectVararg(Expr, Target, TargetCount, TargetTop, MultRet, Regs)
	local Block = self.b
	local Arg = Expr.args[1]
	local Argreg
	local Lreg = self:GetExprLocalReg(Arg)
	if Lreg >= 0 then
		Argreg = Lreg
	else
		Argreg = Regs + 1
		self:CompileExprTempTop(Arg, Argreg)
	end
	local FastcallLabel = Block:EmitLabel()
	Block:EmitABC(Op.FASTCALL1, Lbf.SELECT_VARARG, Argreg, 0)

	self:CompileExprTemp(Expr.func, Regs)
	if Argreg ~= Regs + 1 then
		Block:EmitABC(Op.MOVE, Regs + 1, Argreg, 0)
	end
	Block:EmitABC(Op.GETVARARGS, Regs + 2, 0, 0)
	local CallLabel = Block:EmitLabel()
	if not Block:PatchSkipC(FastcallLabel, CallLabel) then
		Raise(Expr.func.line, "Exceeded jump distance limit; simplify the code to compile")
	end
	Block:EmitABC(Op.CALL, Regs, 0, MultRet and 0 or TargetCount + 1)
	if not TargetTop then
		for Index = 0, TargetCount - 1 do
			Block:EmitABC(Op.MOVE, Target + Index, Regs + Index, 0)
		end
	end
end

function Compiler:CompileExprFastcallN(Expr, Target, TargetCount, TargetTop, MultRet, Regs, Bfid, BfK)
	local Block = self.b
	local Nargs = #Expr.args
	local HasK = BfK ~= nil and BfK >= 0
	local Opc
	if Nargs == 1 then
		Opc = Op.FASTCALL1
	elseif HasK or (Nargs == 2 and self:IsConstant(Expr.args[2])) then
		Opc = Op.FASTCALL2K
	elseif Nargs == 2 then
		Opc = Op.FASTCALL2
	else
		Opc = Op.FASTCALL3
	end
	local Args = {}
	for Index = 1, Nargs do
		local First = Expr.args[Index]
		if Index > 1 and Opc == Op.FASTCALL2K then
			local Cid = self:GetConstantIndex(First)
			if Cid < 0 then
				Raise(Expr.line, "Exceeded constant limit; simplify the code to compile")
			end
			Args[Index] = Cid
		else
			local Reg = self:GetExprLocalReg(First)
			if Reg >= 0 then
				Args[Index] = Reg
			else
				Args[Index] = Regs + Index

				local Saved = self.regTop
				self.regTop = Args[Index] + 1
				Args[Index] = self:CompileExprAutoTemp(First, Args[Index])
				self.regTop = Saved
			end
		end
	end
	local FastcallLabel = Block:EmitLabel()
	Block:EmitABC(Opc, Bfid, Args[1], 0)
	if Opc == Op.FASTCALL3 then
		Block:EmitAux(Args[2] + Args[3] * 256)
	elseif Opc ~= Op.FASTCALL1 then
		Block:EmitAux(HasK and BfK or Args[2])
	end
	for Index = 1, Nargs do
		if Index > 1 and Opc == Op.FASTCALL2K then
			self:EmitLoadK(Regs + Index, Args[Index])
		elseif Args[Index] ~= Regs + Index then
			Block:EmitABC(Op.MOVE, Regs + Index, Args[Index], 0)
		end
	end
	self:CompileExprTemp(Expr.func, Regs)
	local CallLabel = Block:EmitLabel()
	if not Block:PatchSkipC(FastcallLabel, CallLabel) then
		Raise(Expr.func.line, "Exceeded jump distance limit; simplify the code to compile")
	end
	Block:EmitABC(Op.CALL, Regs, Nargs + 1, MultRet and 0 or TargetCount + 1)
	if not TargetTop then
		for Index = 0, TargetCount - 1 do
			Block:EmitABC(Op.MOVE, Target + Index, Regs + Index, 0)
		end
	end
end

function Compiler:CompileExprCall(Expr, Target, TargetCount, TargetTop, MultRet)
	local Rt = self.regTop
	self:CompileExprCallImpl(Expr, Target, TargetCount, TargetTop, MultRet)
	self.regTop = Rt
end

function Compiler:CompileExprCallImpl(Expr, Target, TargetCount, TargetTop, MultRet)
	local Block = self.b
	self:SetDebugLine(Expr)
	if self.opt >= 2 and not Expr.self then
		local Func = self:GetFunctionExpr(Expr.func)
		local Fi = Func and self.functions[Func]
		if Fi and Fi.canInline and self:TryCompileInlinedCall(Expr, Func, Target, TargetCount, MultRet) then
			return
		end
	end
	local Nargs = #Expr.args
	local RegCount = cmathmax(1 + (Expr.self and 1 or 0) + Nargs, TargetCount)
	local Regs
	if TargetTop then
		Regs = self:AllocReg(Expr, RegCount - TargetCount) - TargetCount
	else
		Regs = self:AllocReg(Expr, RegCount)
	end
	local Bfid = -1
	if self.opt >= 1 and not Expr.self then
		local Id = self.builtins[Expr]
		if Id and Id ~= 0 then
			Bfid = Id
		end
	end
	if Bfid == Lbf.SELECT_VARARG then
		if not MultRet and TargetCount == 1 then
			return self:CompileExprSelectVararg(Expr, Target, TargetCount, TargetTop, MultRet, Regs)
		else
			Bfid = -1
		end
	end

	if Bfid == Lbf.BIT32_EXTRACT and Nargs == 3 and self:IsConstant(Expr.args[2]) and self:IsConstant(Expr.args[3]) then
		local Fc, Wc = self.constants[Expr.args[2]], self.constants[Expr.args[3]]
		local function Trunc(Item)
			if Item.t ~= "number" then
				return -1
			end
			return Item.v >= 0 and cmathfloor(Item.v) or cmathceil(Item.v)
		end
		local Fi, Wi = Trunc(Fc), Trunc(Wc)
		if Fi >= 0 and Wi > 0 and Fi + Wi <= 32 then
			local Fwp = Fi + (Wi - 1) * 32
			local Cid = Block:AddConstantNumber(Fwp)
			if Cid < 0 then
				Raise(Expr.line, "Exceeded constant limit; simplify the code to compile")
			end
			return self:CompileExprFastcallN(
				Expr,
				Target,
				TargetCount,
				TargetTop,
				MultRet,
				Regs,
				Lbf.BIT32_EXTRACTK,
				Cid
			)
		end
	end
	local MaxFast = 2
	if Bfid >= 0 and Nargs == 3 and self.version >= 6 then
		for Index = 1, Nargs do
			if self:GetExprLocalReg(Expr.args[Index]) >= 0 then
				MaxFast = 3
				break
			end
		end
	end
	if Bfid >= 0 and Nargs >= 1 and Nargs <= MaxFast then
		if not self:IsExprMultRet(Expr.args[Nargs]) then
			return self:CompileExprFastcallN(Expr, Target, TargetCount, TargetTop, MultRet, Regs, Bfid)
		elseif self.opt >= 2 then
			local Info = BuiltinInfo[Bfid]
			if Info and Nargs == Info.params and Info.noneSafe then
				return self:CompileExprFastcallN(Expr, Target, TargetCount, TargetTop, MultRet, Regs, Bfid)
			end
		end
	end

	local FastPcallId = -1
	if
		self.version >= 14
		and self.opt >= 1
		and not Expr.self
		and Expr.func.k == "Global"
		and self:GlobalState(Expr.func.name) ~= "Written"
	then
		if Expr.func.name == "pcall" and Nargs >= 1 then
			FastPcallId = 0
		elseif Expr.func.name == "xpcall" and Nargs >= 2 then
			FastPcallId = 1
		end
	end
	local Selfreg = 0
	if Expr.self then
		local Fi = Expr.func
		local Reg = self:GetExprLocalReg(Fi.expr)
		if Reg >= 0 then
			Selfreg = Reg
		else
			Selfreg = Regs
			self:CompileExprTempTop(Fi.expr, Selfreg)
		end
	elseif Bfid < 0 and FastPcallId < 0 then
		self:CompileExprTempTop(Expr.func, Regs)
	end
	local MultCall = false
	local Selfn = Expr.self and 1 or 0
	for Index = 1, Nargs do
		if Index == Nargs then
			MultCall = self:CompileExprTempMultRet(Expr.args[Index], Regs + Selfn + Index)
		else
			self:CompileExprTempTop(Expr.args[Index], Regs + Selfn + Index)
		end
	end
	self:SetDebugLineEnd(Expr.func)
	if Expr.self then
		local Fi = Expr.func
		self:SetDebugLine(Fi.indexLine)
		local Cid = self:StringConst(Fi, Fi.index)
		Block:EmitABC(Op.NAMECALL, Regs, Selfreg, Block.GetStringHash(Fi.index))
		Block:EmitAux(Cid)
	elseif Bfid >= 0 or FastPcallId >= 0 then
		local FastcallLabel = Block:EmitLabel()
		if FastPcallId >= 0 then
			Block:EmitABC(Op.FASTPCALL, FastPcallId, Nargs - (MultCall and 1 or 0), 0)
		else
			Block:EmitABC(Op.FASTCALL, Bfid, 0, 0)
		end
		self:CompileExprTemp(Expr.func, Regs)
		local CallLabel = Block:EmitLabel()
		if not Block:PatchSkipC(FastcallLabel, CallLabel) then
			Raise(Expr.func.line, "Exceeded jump distance limit; simplify the code to compile")
		end
	end

	local CanInline = self.curFunc.functionDepth ~= 0 and not MultCall and not MultRet
	if self.version >= 11 and Bfid < 0 and FastPcallId < 0 and CanInline then
		local FbSlot = Block:AddCallTargetSlot(Block:GetInstructionCount())
		Block:EmitABC(Op.CALLFB, Regs, Selfn + Nargs + 1, TargetCount + 1)
		Block:EmitAux(FbSlot)
	else
		Block:EmitABC(Op.CALL, Regs, MultCall and 0 or (Selfn + Nargs + 1), MultRet and 0 or TargetCount + 1)
	end
	if not TargetTop then
		for Index = 0, TargetCount - 1 do
			Block:EmitABC(Op.MOVE, Target + Index, Regs + Index, 0)
		end
	end
end

function Compiler:ShouldShareClosure(Func2)
	local Func = self.functions[Func2]
	if not Func then
		return false
	end
	for _, Uv in Func.upvals do
		local Ul = self.variables[Uv]
		if not Ul then
			return false
		end
		if Ul.written then
			return false
		end
		if Uv.functionDepth ~= 0 or Uv.loopDepth ~= 0 then
			local UnionFind = Ul.init and Ul.init.k == "Function" and Ul.init or nil
			if not UnionFind then
				return false
			end
			if UnionFind ~= Func2 and not self:ShouldShareClosure(UnionFind) then
				return false
			end
		end
	end
	return true
end

function Compiler:CompileExprFunction(Expr, Target)
	local Rt = self.regTop
	local Block = self.b
	local Func = self.functions[Expr]
	local Pid = Block:AddChildFunction(Func.id)
	if Pid < 0 then
		Raise(Expr.line, "Exceeded closure limit; simplify the code to compile")
	end
	local Captures = {}
	for _, Uv in Func.upvals do
		local Reg2 = -1
		local Rec = self.locals[Uv]
		if Rec and Rec.allocated then
			Reg2 = Rec.reg
		end
		if Reg2 >= 0 then
			local Ul = self.variables[Uv]
			local Immutable = not Ul or not Ul.written
			Captures[#Captures + 1] = { Immutable and 0 or 1, Reg2 }
		elseif self.locstants[Uv] then
			local Reg = self:AllocReg(Expr, 1)
			self:CompileExprConstant(Expr, self.locstants[Uv], Reg)
			Captures[#Captures + 1] = { 0, Reg }
		else
			Captures[#Captures + 1] = { 2, self:GetUpval(Uv) }
		end
	end
	local Shared = -1
	if self.opt >= 1 and self:ShouldShareClosure(Expr) and not self.setfenvUsed then
		local Cid = Block:AddConstantClosure(Func.id)
		if Cid >= 0 and Cid < 32768 then
			Shared = Cid
		end
	end
	if Shared >= 0 then
		Block:EmitAD(Op.DUPCLOSURE, Target, Shared)
	else
		Block:EmitAD(Op.NEWCLOSURE, Target, Pid)
	end
	for _, Item in Captures do
		Block:EmitABC(Op.CAPTURE, Item[1], Item[2], 0)
	end
	self.regTop = Rt
end

local function CmpJumpOp(Op2, Not)
	if Op2 == "CompareNe" then
		return Not and Op.JUMPIFEQ or Op.JUMPIFNOTEQ
	elseif Op2 == "CompareEq" then
		return Not and Op.JUMPIFNOTEQ or Op.JUMPIFEQ
	elseif Op2 == "CompareLt" or Op2 == "CompareGt" then
		return Not and Op.JUMPIFNOTLT or Op.JUMPIFLT
	end
	return Not and Op.JUMPIFNOTLE or Op.JUMPIFLE
end

function Compiler:CompileCompareJump(Expr, Not)
	local Rt = self.regTop
	local Block = self.b
	local IsEq = Expr.op == "CompareEq" or Expr.op == "CompareNe"
	local Left, Right = Expr.left, Expr.right
	local OperandIsConstant = self:IsConstant(Right)
	if IsEq and not OperandIsConstant then
		OperandIsConstant = self:IsConstant(Left)
		if OperandIsConstant then
			Left, Right = Right, Left
		end
	end
	if OperandIsConstant and self.constants[Right].t == "integer" then
		OperandIsConstant = false
	end
	local Rl = self:CompileExprAuto(Left)
	local JumpLabel
	if IsEq and OperandIsConstant then
		local Cv = self.constants[Right]
		local Opc, Cid
		local Flip = ((Expr.op == "CompareEq") == Not) and 2147483648 or 0
		if Cv.t == "nil" then
			Opc, Cid = Op.JUMPXEQKNIL, 0
		elseif Cv.t == "boolean" then
			Opc, Cid = Op.JUMPXEQKB, Cv.v and 1 or 0
		elseif Cv.t == "number" then
			Opc, Cid = Op.JUMPXEQKN, self:GetConstantIndex(Right)
		else
			Opc, Cid = Op.JUMPXEQKS, self:GetConstantIndex(Right)
		end
		if Cid < 0 then
			Raise(Expr.line, "Exceeded constant limit; simplify the code to compile")
		end
		JumpLabel = Block:EmitLabel()
		Block:EmitAD(Opc, Rl, 0)
		Block:EmitAux(Cid + Flip)
	else
		local Opc = CmpJumpOp(Expr.op, Not)
		local Rr = self:CompileExprAuto(Right)
		JumpLabel = Block:EmitLabel()
		if Expr.op == "CompareGt" or Expr.op == "CompareGe" then
			Block:EmitAD(Opc, Rr, 0)
			Block:EmitAux(Rl)
		else
			Block:EmitAD(Opc, Rl, 0)
			Block:EmitAux(Rr)
		end
	end
	self.regTop = Rt
	return JumpLabel
end

function Compiler:CompileConditionValue(Node, Target, SkipJump, OnlyTruth)
	local Block = self.b
	local Cv = self.constants[Node]
	if Cv then
		if Truthy(Cv) == OnlyTruth then
			if Target then
				self:CompileExprTemp(Node, Target)
			end
			SkipJump[#SkipJump + 1] = Block:EmitLabel()
			Block:EmitAD(Op.JUMP, 0, 0)
		end
		return
	end
	local Key = Node.k
	if Key == "Binary" then
		local Op2 = Node.op
		if Op2 == "And" or Op2 == "Or" then
			if OnlyTruth == (Op2 == "And") then
				local ElseJump = {}
				self:CompileConditionValue(Node.left, nil, ElseJump, not OnlyTruth)
				self:CompileConditionValue(Node.right, Target, SkipJump, OnlyTruth)
				local ElseLabel = Block:EmitLabel()
				self:PatchJumps(Node, ElseJump, ElseLabel)
			else
				self:CompileConditionValue(Node.left, Target, SkipJump, OnlyTruth)
				self:CompileConditionValue(Node.right, Target, SkipJump, OnlyTruth)
			end
			return
		elseif Iscompare[Op2] then
			if Target then
				Block:EmitABC(Op.LOADB, Target, OnlyTruth and 1 or 0, 0)
			end
			local JumpLabel = self:CompileCompareJump(Node, not OnlyTruth)
			SkipJump[#SkipJump + 1] = JumpLabel
			return
		end
	elseif Key == "Unary" then
		if not Target and Node.op == "Not" then
			self:CompileConditionValue(Node.expr, Target, SkipJump, not OnlyTruth)
			return
		end
	elseif Key == "Group" then
		self:CompileConditionValue(Node.expr, Target, SkipJump, OnlyTruth)
		return
	end
	local Rt = self.regTop
	local Reg
	if Target then
		Reg = Target
		self:CompileExprTemp(Node, Reg)
	else
		Reg = self:CompileExprAuto(Node)
	end
	SkipJump[#SkipJump + 1] = Block:EmitLabel()
	Block:EmitAD(OnlyTruth and Op.JUMPIF or Op.JUMPIFNOT, Reg, 0)
	self.regTop = Rt
end

function Compiler:IsConditionFast(Node)
	if self.constants[Node] then
		return true
	end
	if Node.k == "Binary" then
		return Node.op == "And" or Node.op == "Or" or Iscompare[Node.op] == true
	elseif Node.k == "Group" then
		return self:IsConditionFast(Node.expr)
	end
	return false
end

function Compiler:CompileExprAndOr(Expr, Target, TargetTemp)
	local Block = self.b
	local And = Expr.op == "And"
	local Rt = self.regTop
	local Cl = self.constants[Expr.left]
	if Cl then
		self:CompileExpr((And == Truthy(Cl)) and Expr.right or Expr.left, Target, TargetTemp)
		return
	end
	if not self:IsConditionFast(Expr.left) then
		local Reg = self:GetExprLocalReg(Expr.right)
		if Reg >= 0 then
			local Lr = self:CompileExprAuto(Expr.left)
			Block:EmitABC(And and Op.AND or Op.OR, Target, Lr, Reg)
			self.regTop = Rt
			return
		end
		local Cid = self:GetConstantIndex(Expr.right)
		if Cid >= 0 and Cid <= 255 then
			local Lr = self:CompileExprAuto(Expr.left)
			Block:EmitABC(And and Op.ANDK or Op.ORK, Target, Lr, Cid)
			self.regTop = Rt
			return
		end
	end
	local Reg = TargetTemp and Target or self:AllocReg(Expr, 1)
	local SkipJump = {}
	self:CompileConditionValue(Expr.left, Reg, SkipJump, not And)
	self:CompileExprTemp(Expr.right, Reg)
	local MoveLabel = Block:EmitLabel()
	self:PatchJumps(Expr, SkipJump, MoveLabel)
	if Target ~= Reg then
		Block:EmitABC(Op.MOVE, Target, Reg, 0)
	end
	self.regTop = Rt
end

function Compiler:CompileExprUnary(Expr, Target)
	if Expr.op == "Minus" and Expr.expr.k == "Int" then
		local Hi, Lo = Expr.expr.hi, Expr.expr.lo
		Lo = (4294967296 - Lo) % 4294967296
		Hi = (4294967295 - Hi + (Lo == 0 and 1 or 0)) % 4294967296
		self:EmitLoadK(Target, self:IntegerConst(Expr, Hi, Lo))
		return
	end
	local Rt = self.regTop
	local Re = self:CompileExprAuto(Expr.expr)
	local Op2 = Expr.op == "Not" and Op.NOT or (Expr.op == "Minus" and Op.MINUS or Op.LENGTH)
	self.b:EmitABC(Op2, Target, Re, 0)
	self.regTop = Rt
end

local function UnrollConcats(Args)
	while true do
		local Be = Args[#Args]
		if Be.k ~= "Binary" or Be.op ~= "Concat" then
			break
		end
		Args[#Args] = Be.left
		Args[#Args + 1] = Be.right
	end
end

function Compiler:CompileExprBinary(Expr, Target, TargetTemp)
	local Rt = self.regTop
	local Block = self.b
	local Op2 = Expr.op
	if Arith[Op2] then
		if Op2 == "FloorDiv" and self.version < 4 then
			Raise(Expr.line, "Floor division requires bytecode version 4 or newer")
		end
		local Rc = self:GetConstantNumber(Expr.right)
		if Rc >= 0 and Rc <= 255 then
			local Rl = self:CompileExprAuto(Expr.left)
			Block:EmitABC(Op[Arithk[Op2]], Target, Rl, Rc)
		else
			local Done = false
			if (Op2 == "Sub" or Op2 == "Div") and self.version >= 5 then
				local Lc = self:GetConstantNumber(Expr.left)
				if Lc >= 0 and Lc <= 255 then
					local Rr = self:CompileExprAuto(Expr.right)
					Block:EmitABC(Op2 == "Sub" and Op.SUBRK or Op.DIVRK, Target, Lc, Rr)
					Done = true
				end
			end
			if not Done then
				local Rl = self:CompileExprAuto(Expr.left)
				local Rr = self:CompileExprAuto(Expr.right)
				Block:EmitABC(Op[Arith[Op2]], Target, Rl, Rr)
			end
		end
	elseif Op2 == "Concat" then
		local Args = { Expr.left, Expr.right }
		UnrollConcats(Args)
		local Regs = self:AllocReg(Expr, #Args)
		for Index, First in Args do
			self:CompileExprTempTop(First, Regs + Index - 1)
		end
		Block:EmitABC(Op.CONCAT, Target, Regs, Regs + #Args - 1)
	elseif Iscompare[Op2] then
		local JumpLabel = self:CompileCompareJump(Expr, false)
		Block:EmitABC(Op.LOADB, Target, 0, 1)
		local ThenLabel = Block:EmitLabel()
		Block:EmitABC(Op.LOADB, Target, 1, 0)
		self:PatchJump(Expr, JumpLabel, ThenLabel)
	else
		self:CompileExprAndOr(Expr, Target, TargetTemp)
	end
	self.regTop = Rt
end

function Compiler:CompileExprIfElseAndOr(And, Creg, Other, Target)
	local Cid = self:GetConstantIndex(Other)
	if Cid >= 0 and Cid <= 255 then
		self.b:EmitABC(And and Op.ANDK or Op.ORK, Target, Creg, Cid)
	else
		local Rt = self.regTop
		local Oreg = self:CompileExprAuto(Other)
		self.b:EmitABC(And and Op.AND or Op.OR, Target, Creg, Oreg)
		self.regTop = Rt
	end
end

function Compiler:CompileExprIfElseLocal(Expr, Target, TargetTemp)
	local Block = self.b
	local SkipElse = self:IsConstantTrue(Expr.condition)
	local OldLocals = #self.localStack
	local ElseJump = 0
	local Rt = self.regTop
	local Reg = self:AllocReg(Expr, 1)
	self:CompileExprTemp(Expr.condition, Reg)
	self:PushLocal(Expr.conditionLocal, Reg)
	if not SkipElse then
		ElseJump = Block:EmitLabel()
		Block:EmitAD(Op.JUMPIFNOT, Reg, 0)
	end
	self:CompileExpr(Expr.trueExpr, Target, TargetTemp)
	self:CloseLocals(OldLocals)
	self:PopLocals(OldLocals)
	self.regTop = Rt
	if SkipElse then
		return
	end
	local ThenLabel = Block:EmitLabel()
	Block:EmitAD(Op.JUMP, 0, 0)
	local ElseLabel = Block:EmitLabel()
	self:CompileExpr(Expr.falseExpr, Target, TargetTemp)
	local EndLabel = Block:EmitLabel()
	self:PatchJump(Expr, ElseJump, ElseLabel)
	self:PatchJump(Expr, ThenLabel, EndLabel)
end

function Compiler:CompileExprIfElse(Expr, Target, TargetTemp)
	local Block = self.b
	if Expr.conditionLocal then
		return self:CompileExprIfElseLocal(Expr, Target, TargetTemp)
	end
	if self:IsConstant(Expr.condition) then
		if self:IsConstantTrue(Expr.condition) then
			self:CompileExpr(Expr.trueExpr, Target, TargetTemp)
		else
			self:CompileExpr(Expr.falseExpr, Target, TargetTemp)
		end
		return
	end
	local Creg = self:GetExprLocalReg(Expr.condition)
	if Creg >= 0 then
		if
			Creg == self:GetExprLocalReg(Expr.trueExpr)
			and (self:GetExprLocalReg(Expr.falseExpr) >= 0 or self:IsConstant(Expr.falseExpr))
		then
			return self:CompileExprIfElseAndOr(false, Creg, Expr.falseExpr, Target)
		elseif
			Creg == self:GetExprLocalReg(Expr.falseExpr)
			and (self:GetExprLocalReg(Expr.trueExpr) >= 0 or self:IsConstant(Expr.trueExpr))
		then
			return self:CompileExprIfElseAndOr(true, Creg, Expr.trueExpr, Target)
		end
	end
	local ElseJump = {}
	self:CompileConditionValue(Expr.condition, nil, ElseJump, false)
	self:CompileExpr(Expr.trueExpr, Target, TargetTemp)
	local ThenLabel = Block:EmitLabel()
	Block:EmitAD(Op.JUMP, 0, 0)
	local ElseLabel = Block:EmitLabel()
	self:CompileExpr(Expr.falseExpr, Target, TargetTemp)
	local EndLabel = Block:EmitLabel()
	self:PatchJumps(Expr, ElseJump, ElseLabel)
	self:PatchJump(Expr, ThenLabel, EndLabel)
end

function Compiler:CompileExprInterpString(Expr, Target, TargetTemp)
	local Block = self.b
	local function Esc(Str)
		return (Str:gsub("%%", "%%%%"))
	end
	local Skipped = 0
	local Parts = {}
	for Idx, Str in Expr.strings do
		Parts[#Parts + 1] = Esc(Str)
		if Idx <= #Expr.expressions then
			local Item = self.constants[Expr.expressions[Idx]]
			if Item and Item.t == "string" then
				Parts[#Parts + 1] = Esc(Item.v)
				Skipped += 1
			else
				Parts[#Parts + 1] = "%*"
			end
		end
	end
	local FormatString = ctableconcat(Parts)
	local Fidx = self:StringConst(Expr, FormatString)
	local Rt = self.regTop
	local RegCount = 2 + #Expr.expressions - Skipped
	local TargetTop = TargetTemp and Target == self.regTop - 1
	local BaseReg
	if TargetTop then
		BaseReg = self:AllocReg(Expr, RegCount - 1) - 1
	else
		BaseReg = self:AllocReg(Expr, RegCount)
	end
	self:EmitLoadK(BaseReg, Fidx)
	local Sk = 0
	for Index, Sub in Expr.expressions do
		local Item = self.constants[Sub]
		if not Item or Item.t ~= "string" then
			self:CompileExprTempTop(Sub, BaseReg + 1 + Index - Sk)
		else
			Sk += 1
		end
	end
	local Mcid = self:StringConst(Expr, "format")
	Block:EmitABC(Op.NAMECALL, BaseReg, BaseReg, Block.GetStringHash("format"))
	Block:EmitAux(Mcid)
	Block:EmitABC(Op.CALL, BaseReg, #Expr.expressions + 2 - Skipped, 2)
	if Target ~= BaseReg then
		Block:EmitABC(Op.MOVE, Target, BaseReg, 0)
	end
	self.regTop = Rt
end

local function EncodeHashSize(HashSize)
	if HashSize == 0 then
		return 0
	end
	local Log2 = 0
	while 2 ^ Log2 < HashSize do
		Log2 += 1
	end
	return Log2 + 1
end

function Compiler:CompileExprTable(Expr, Target, TargetTemp)
	local Block = self.b
	local Items = Expr.items
	if #Items == 0 then
		local Shape = self.tableShapes[Expr] or { hashSize = 0, arraySize = 0 }
		Block:EmitABC(Op.NEWTABLE, Target, EncodeHashSize(Shape.hashSize), 0)
		Block:EmitAux(Shape.arraySize)
		return
	end
	local ArraySize, HashSize, RecordSize, IndexSize = 0, 0, 0, 0
	for _, Item in Items do
		if Item.kind == "List" then
			ArraySize += 1
		else
			HashSize += 1
		end
		if Item.kind == "Record" then
			RecordSize += 1
		end
	end
	if ArraySize == 0 and HashSize > 0 then
		for _, Item in Items do
			local Ck = Item.key and self.constants[Item.key]
			if Ck and Ck.t == "number" and Ck.v == IndexSize + 1 then
				IndexSize += 1
			end
		end
		if HashSize == RecordSize + IndexSize then
			HashSize = RecordSize
		else
			IndexSize = 0
		end
	end
	local EncodedHashSize = EncodeHashSize(HashSize)
	local Rt = self.regTop
	local Reg = TargetTemp and Target or self:AllocReg(Expr, 1)
	local UsedTemplate = false
	local LastKeyVal = {}
	if ArraySize == 0 and IndexSize == 0 and HashSize == RecordSize and RecordSize >= 1 and RecordSize <= 32 then
		local Keys, Order, Map = {}, {}, {}
		for _, Item in Items do
			local KeyCid = self:StringConst(Expr, Item.key.value)
			local ValueCid = self.version >= 7 and self:GetConstantIndex(Item.value) or -1
			if not (Map[KeyCid] == -1) then
				if Map[KeyCid] == nil then
					Order[#Order + 1] = KeyCid
				end
				Map[KeyCid] = ValueCid
			end
		end
		local Consts, HasConstants = {}, false
		for Index, KeyCid in Order do
			Keys[Index] = KeyCid
			Consts[Index] = Map[KeyCid]
			if Consts[Index] >= 0 then
				HasConstants = true
			end
		end
		local Tid = Block:AddConstantTable(Keys, HasConstants and Consts or nil)
		if Tid < 0 then
			Raise(Expr.line, "Exceeded constant limit; simplify the code to compile")
		end
		if Tid < 32768 then
			Block:EmitAD(Op.DUPTABLE, Reg, Tid)
			UsedTemplate = true
			LastKeyVal = Map
		end
	end
	if not UsedTemplate then
		local Last = Items[#Items]
		local TrailingVarargs = Last and Last.kind == "List" and Last.value.k == "Varargs"
		local ArrayAllocation = ArraySize - (TrailingVarargs and 1 or 0) + IndexSize
		Block:EmitABC(Op.NEWTABLE, Reg, EncodedHashSize, 0)
		Block:EmitAux(ArrayAllocation)
	end
	local ArrayChunkSize = cmathmin(16, ArraySize)
	local ArrayChunkReg = self:AllocReg(Expr, ArrayChunkSize)
	local ArrayChunkCurrent = 0
	local ArrayIndex = 1
	local MultRet = false
	for Index, Item in Items do
		local Key, Value = Item.key, Item.value
		if Key and Key.k == "Str" and next(LastKeyVal) ~= nil then
			local Vc = LastKeyVal[Block:AddConstantString(Key.value)]
			if Vc and Vc >= 0 then
				continue
			end
		end
		self:SetDebugLine(Value)
		if self.cov >= 2 then
			Block:EmitABC(Op.COVERAGE, 0, 0, 0)
		end
		if ArrayChunkCurrent > 0 and (Key or ArrayChunkCurrent == ArrayChunkSize) then
			Block:EmitABC(Op.SETLIST, Reg, ArrayChunkReg, ArrayChunkCurrent + 1)
			Block:EmitAux(ArrayIndex)
			ArrayIndex += ArrayChunkCurrent
			ArrayChunkCurrent = 0
		end
		if Key then
			local Rsi = self.regTop
			local Lv = self:CompileLValueIndex(Reg, Key)
			local Rv = self:CompileExprAuto(Value)
			self:CompileAssign(Lv, Rv)
			self.regTop = Rsi
		else
			local Temp = ArrayChunkReg + ArrayChunkCurrent
			if Index == #Items then
				MultRet = self:CompileExprTempMultRet(Value, Temp)
			else
				self:CompileExprTempTop(Value, Temp)
			end
			ArrayChunkCurrent += 1
		end
	end
	if ArrayChunkCurrent > 0 then
		Block:EmitABC(Op.SETLIST, Reg, ArrayChunkReg, MultRet and 0 or ArrayChunkCurrent + 1)
		Block:EmitAux(ArrayIndex)
	end
	if Target ~= Reg then
		Block:EmitABC(Op.MOVE, Target, Reg, 0)
	end
	self.regTop = Rt
end

function Compiler:CompileExprIndexName(Expr, Target, TargetTemp)
	local Block = self.b
	self:SetDebugLine(Expr)
	local ImportRoot, Import1, Import2
	if Expr.expr.k == "IndexName" then
		if Expr.expr.expr.k == "Global" then
			ImportRoot = Expr.expr.expr
			Import1 = Expr.expr
			Import2 = Expr
		end
	elseif Expr.expr.k == "Global" then
		ImportRoot = Expr.expr
		Import1 = Expr
	end
	if ImportRoot and self.opt >= 1 and self:GlobalState(ImportRoot.name) == "Default" then
		local Id0 = self:StringConst(Expr, ImportRoot.name)
		local Id1 = self:StringConst(Expr, Import1.index)
		local Id2 = Import2 and self:StringConst(Expr, Import2.index) or -1
		if Id0 < 1024 and Id1 < 1024 and Id2 < 1024 then
			local Iid = Import2 and Block.GetImportId(Id0, Id1, Id2) or Block.GetImportId(Id0, Id1)
			local Cid = Block:AddImport(Iid)
			if Cid >= 0 and Cid < 32768 then
				Block:EmitAD(Op.GETIMPORT, Target, Cid)
				Block:EmitAux(Iid)
				return
			end
		end
	end
	local Rt = self.regTop
	local Reg = Target
	local LocalReg = self:GetExprLocalReg(Expr.expr)
	if LocalReg >= 0 then
		Reg = LocalReg
	elseif TargetTemp then
		Reg = self:CompileExprAutoTemp(Expr.expr, Target)
	else
		Reg = self:CompileExprAuto(Expr.expr)
	end
	self:SetDebugLine(Expr.indexLine)
	local Cid = self:StringConst(Expr, Expr.index)
	Block:EmitABC(Op.GETTABLEKS, Target, Reg, Block.GetStringHash(Expr.index))
	Block:EmitAux(Cid)
	self.regTop = Rt
end

function Compiler:CompileExprIndexExpr(Expr, Target)
	local Rt = self.regTop
	local Block = self.b
	local Cv = self.constants[Expr.index]
	if Cv and Cv.t == "number" and Cv.v >= 1 and Cv.v <= 256 and Cv.v == cmathfloor(Cv.v) then
		local Rtbl = self:CompileExprAuto(Expr.expr)
		self:SetDebugLine(Expr.index)
		Block:EmitABC(Op.GETTABLEN, Target, Rtbl, Cv.v - 1)
	elseif Cv and Cv.t == "string" then
		local Cid = self:StringConst(Expr, Cv.v)
		local Rtbl = self:CompileExprAuto(Expr.expr)
		self:SetDebugLine(Expr.index)
		Block:EmitABC(Op.GETTABLEKS, Target, Rtbl, Block.GetStringHash(Cv.v))
		Block:EmitAux(Cid)
	else
		local Rtbl = self:CompileExprAuto(Expr.expr)
		local Ri = self:CompileExprAuto(Expr.index)
		self:SetDebugLine(Expr.index)
		Block:EmitABC(Op.GETTABLE, Target, Rtbl, Ri)
	end
	self.regTop = Rt
end

function Compiler:CompileExprGlobal(Expr, Target)
	local Block = self.b
	if self.opt >= 1 and self:GlobalState(Expr.name) ~= "Written" then
		local Id0 = self:StringConst(Expr, Expr.name)
		if Id0 < 1024 then
			local Iid = Block.GetImportId(Id0)
			local Cid = Block:AddImport(Iid)
			if Cid >= 0 and Cid < 32768 then
				Block:EmitAD(Op.GETIMPORT, Target, Cid)
				Block:EmitAux(Iid)
				return
			end
		end
	end
	local Cid = self:StringConst(Expr, Expr.name)
	Block:EmitABC(Op.GETGLOBAL, Target, 0, Block.GetStringHash(Expr.name))
	Block:EmitAux(Cid)
end

function Compiler:CompileExpr(Node, Target, TargetTemp)
	self:SetDebugLine(Node)
	if self.cov >= 2 then
		self.b:EmitABC(Op.COVERAGE, 0, 0, 0)
	end
	local Cv = self.constants[Node]
	if Cv then
		self:CompileExprConstant(Node, Cv, Target)
		return
	end
	local Key = Node.k
	local Block = self.b
	if Key == "Group" or Key == "Assert" then
		self:CompileExpr(Node.expr, Target, TargetTemp)
	elseif Key == "Nil" then
		Block:EmitABC(Op.LOADNIL, Target, 0, 0)
	elseif Key == "Bool" then
		Block:EmitABC(Op.LOADB, Target, Node.value and 1 or 0, 0)
	elseif Key == "Num" then
		local Cid = Block:AddConstantNumber(Node.value)
		if Cid < 0 then
			Raise(Node.line, "Exceeded constant limit; simplify the code to compile")
		end
		self:EmitLoadK(Target, Cid)
	elseif Key == "Str" then
		self:EmitLoadK(Target, self:StringConst(Node, Node.value))
	elseif Key == "Int" then
		self:EmitLoadK(Target, self:IntegerConst(Node, Node.hi, Node.lo))
	elseif Key == "Local" then
		local Reg = self:GetExprLocalReg(Node)
		if Reg >= 0 then
			if self.opt == 0 or Target ~= Reg then
				Block:EmitABC(Op.MOVE, Target, Reg, 0)
			end
		else
			Block:EmitABC(Op.GETUPVAL, Target, self:GetUpval(Node["local"]), 0)
		end
	elseif Key == "Global" then
		self:CompileExprGlobal(Node, Target)
	elseif Key == "Varargs" then
		self:CompileExprVarargs(Node, Target, 1)
	elseif Key == "Call" then
		if TargetTemp and Target == self.regTop - 1 then
			self:CompileExprCall(Node, Target, 1, true)
		else
			self:CompileExprCall(Node, Target, 1)
		end
	elseif Key == "IndexName" then
		self:CompileExprIndexName(Node, Target, TargetTemp)
	elseif Key == "IndexExpr" then
		self:CompileExprIndexExpr(Node, Target)
	elseif Key == "Function" then
		self:CompileExprFunction(Node, Target)
	elseif Key == "Table" then
		self:CompileExprTable(Node, Target, TargetTemp)
	elseif Key == "Unary" then
		self:CompileExprUnary(Node, Target)
	elseif Key == "Binary" then
		self:CompileExprBinary(Node, Target, TargetTemp)
	elseif Key == "IfElse" then
		self:CompileExprIfElse(Node, Target, TargetTemp)
	elseif Key == "Interp" then
		self:CompileExprInterpString(Node, Target, TargetTemp)
	else
		Raise(Node.line, "Unknown expression type %s", ctostring(Key))
	end
end

function Compiler:CompileExprTemp(Node, Target)
	self:CompileExpr(Node, Target, true)
end

function Compiler:CompileExprAutoTemp(Node, Target, ForbiddenSourceReg)
	if self.opt == 0 then
		self:CompileExprTemp(Node, Target)
		return Target
	end
	local Block = self.b
	local Marker = Block:EmitLabel()
	self:CompileExprTemp(Node, Target)

	if Block:EmitLabel() == Marker + 1 then
		local Insn = Block:LastInstruction()
		if Insn % 256 == Op.MOVE and (Insn // 256) % 256 == Target then
			local Src = (Insn // 65536) % 256

			if not self.regCaptured[Src] and Src ~= ForbiddenSourceReg then
				Block:UndoEmit()
				Target = Src
			end
		end
	end
	return Target
end

function Compiler:CompileExprAuto(Node)
	local Reg = self:GetExprLocalReg(Node)
	if Reg >= 0 then
		return Reg
	end
	Reg = self:AllocReg(Node, 1)
	return self:CompileExprAutoTemp(Node, Reg)
end

function Compiler:CompileExprSide(Node)
	local Key = Node.k
	if Key == "Local" or Key == "Global" or Key == "Varargs" or Key == "Function" or self:IsConstant(Node) then
		return
	end
	local Rt = self.regTop
	self:CompileExprAuto(Node)
	self.regTop = Rt
end

function Compiler:CompileExprTempN(Node, Target, TargetCount, TargetTop)
	if TargetCount == 255 then
		Raise(Node.line, "Exceeded result count limit; simplify the code to compile")
	end
	if Node.k == "Call" then
		self:CompileExprCall(Node, Target, TargetCount, TargetTop)
	elseif Node.k == "Varargs" then
		self:CompileExprVarargs(Node, Target, TargetCount)
	else
		self:CompileExprTemp(Node, Target)
		for Index = 1, TargetCount - 1 do
			self.b:EmitABC(Op.LOADNIL, Target + Index, 0, 0)
		end
	end
end

function Compiler:CompileExprListTemp(List, Target, TargetCount, TargetTop)
	local Count = #List
	if Count == TargetCount then
		for Index = 1, Count do
			self:CompileExprTemp(List[Index], Target + Index - 1)
		end
	elseif Count > TargetCount then
		for Index = 1, TargetCount do
			self:CompileExprTemp(List[Index], Target + Index - 1)
		end
		for Index = TargetCount + 1, Count do
			self:CompileExprSide(List[Index])
		end
	elseif Count > 0 then
		for Index = 1, Count - 1 do
			self:CompileExprTemp(List[Index], Target + Index - 1)
		end
		self:CompileExprTempN(List[Count], Target + Count - 1, TargetCount - (Count - 1), TargetTop)
	else
		for Index = 0, TargetCount - 1 do
			self.b:EmitABC(Op.LOADNIL, Target + Index, 0, 0)
		end
	end
end

function Compiler:CompileLValueIndex(Reg, Index)
	local Ck = self.constants[Index]
	if Ck and Ck.t == "number" and Ck.v >= 1 and Ck.v <= 256 and Ck.v == cmathfloor(Ck.v) then
		return { kind = "indexnumber", reg = Reg, number = Ck.v - 1, line = Index.line }
	elseif Ck and Ck.t == "string" then
		return { kind = "indexname", reg = Reg, name = Ck.v, line = Index.line }
	end
	return { kind = "indexexpr", reg = Reg, index = self:CompileExprAuto(Index), line = Index.line }
end

function Compiler:CompileLValue(Node)
	self:SetDebugLine(Node)
	local Key = Node.k
	if Key == "Local" then
		local Reg = self:GetExprLocalReg(Node)
		if Reg >= 0 then
			return { kind = "local", reg = Reg, line = Node.line }
		end
		return { kind = "upval", upval = self:GetUpval(Node["local"]), line = Node.line }
	elseif Key == "Global" then
		return { kind = "global", name = Node.name, line = Node.line }
	elseif Key == "IndexName" then
		local Reg = self:CompileExprAuto(Node.expr)
		return { kind = "indexname", reg = Reg, name = Node.index, line = Node.line }
	elseif Key == "IndexExpr" then
		local Reg = self:CompileExprAuto(Node.expr)
		return self:CompileLValueIndex(Reg, Node.index)
	end
	Raise(Node.line, "Unexpected expression type in assignment")
end

function Compiler:CompileLValueUse(Lv, Reg, Set)
	self:SetDebugLine(Lv.line)
	local Block = self.b
	local Kind = Lv.kind
	if Kind == "local" then
		if Set then
			Block:EmitABC(Op.MOVE, Lv.reg, Reg, 0)
		else
			Block:EmitABC(Op.MOVE, Reg, Lv.reg, 0)
		end
	elseif Kind == "upval" then
		Block:EmitABC(Set and Op.SETUPVAL or Op.GETUPVAL, Reg, Lv.upval, 0)
	elseif Kind == "global" then
		local Cid = self:StringConst(Lv, Lv.name)
		Block:EmitABC(Set and Op.SETGLOBAL or Op.GETGLOBAL, Reg, 0, Block.GetStringHash(Lv.name))
		Block:EmitAux(Cid)
	elseif Kind == "indexname" then
		local Cid = self:StringConst(Lv, Lv.name)
		Block:EmitABC(Set and Op.SETTABLEKS or Op.GETTABLEKS, Reg, Lv.reg, Block.GetStringHash(Lv.name))
		Block:EmitAux(Cid)
	elseif Kind == "indexnumber" then
		Block:EmitABC(Set and Op.SETTABLEN or Op.GETTABLEN, Reg, Lv.reg, Lv.number)
	else
		Block:EmitABC(Set and Op.SETTABLE or Op.GETTABLE, Reg, Lv.reg, Lv.index)
	end
end

function Compiler:CompileAssign(Lv, Source)
	self:CompileLValueUse(Lv, Source, true)
end

function Compiler:AlwaysTerminates(Node)
	local Key = Node.k
	if Key == "Block" then
		for _, Str in Node.body do
			if self:AlwaysTerminates(Str) then
				return true
			end
		end
		return false
	elseif Key == "Return" or Key == "Break" or Key == "Continue" then
		return true
	elseif Key == "If" then
		if self:IsConstantTrue(Node.condition) then
			return self:AlwaysTerminates(Node.thenbody)
		end
		if self:IsConstantFalse(Node.condition) and Node.elsebody then
			return self:AlwaysTerminates(Node.elsebody)
		end
		return Node.elsebody ~= nil and self:AlwaysTerminates(Node.thenbody) and self:AlwaysTerminates(Node.elsebody)
	end
	return false
end

return {
	UnrollConcats = UnrollConcats,
}
end)()

modules["Statements"] = (function()
local AstUtils = modules["AstUtils"]
local CompilerBase = modules["CompilerBase"]
local CompilerConstants = modules["CompilerConstants"]
local CostModel = modules["CostModel"]
local Expressions = modules["Expressions"]

local ForEachChild = AstUtils.ForEachChild
local Raise = AstUtils.Raise
local Compiler = CompilerBase.Compiler
local Op = CompilerConstants.Op
local Arith = CostModel.Arith
local Arithk = CostModel.Arithk
local ComputeCost = CostModel.ComputeCost
local Unwrap = CostModel.Unwrap
local UnrollConcats = Expressions.UnrollConcats

local function IsStatBreak(Node)
	if Node.k == "Block" then
		return #Node.body == 1 and Node.body[1].k == "Break"
	end
	return Node.k == "Break"
end

local function ExtractStatContinue(Block)
	if #Block.body == 1 and Block.body[1].k == "Continue" then
		return Block.body[1]
	end
	return nil
end

function Compiler:CompileStatIfLocal(Stat)
	local Block = self.b
	local ThenTerminates = self:AlwaysTerminates(Stat.thenbody)
	local SkipElse = self:IsConstantTrue(Stat.condition)
	local OldLocals = #self.localStack
	local ElseJump = 0
	local Rt = self.regTop
	local Reg = self:AllocReg(Stat, 1)
	self:CompileExprTemp(Stat.condition, Reg)
	self:PushLocal(Stat.conditionLocal, Reg)
	if not SkipElse then
		ElseJump = Block:EmitLabel()
		Block:EmitAD(Op.JUMPIFNOT, Reg, 0)
	end
	self:CompileStat(Stat.thenbody)
	if not ThenTerminates then
		self:CloseLocals(OldLocals)
	end
	self:PopLocals(OldLocals)
	self.regTop = Rt
	if SkipElse then
		return
	end
	if Stat.elsebody then
		if ThenTerminates then
			local ElseLabel = Block:EmitLabel()
			self:CompileStat(Stat.elsebody)
			self:PatchJump(Stat, ElseJump, ElseLabel)
		else
			local ThenLabel = Block:EmitLabel()
			Block:EmitAD(Op.JUMP, 0, 0)
			local ElseLabel = Block:EmitLabel()
			self:CompileStat(Stat.elsebody)
			local EndLabel = Block:EmitLabel()
			self:PatchJump(Stat, ElseJump, ElseLabel)
			self:PatchJump(Stat, ThenLabel, EndLabel)
		end
	else
		local EndLabel = Block:EmitLabel()
		self:PatchJump(Stat, ElseJump, EndLabel)
	end
end

function Compiler:CompileStatIf(Stat)
	local Block = self.b
	if Stat.conditionLocal then
		return self:CompileStatIfLocal(Stat)
	end
	if self:IsConstantFalse(Stat.condition) then
		if Stat.elsebody then
			self:CompileStat(Stat.elsebody)
		end
		return
	end
	local Cand = Stat.condition
	if Cand.k == "Binary" and Cand.op == "And" and self:IsConstantFalse(Cand.right) then
		self:CompileExprSide(Cand.left)
		if Stat.elsebody then
			self:CompileStat(Stat.elsebody)
		end
		return
	end
	local Loop = self.loops[#self.loops]
	if not Stat.elsebody and IsStatBreak(Stat.thenbody) and not self:AreLocalsCaptured(Loop.localOffset) then
		local ElseJump = {}
		self:CompileConditionValue(Stat.condition, nil, ElseJump, true)
		for _, Other in ElseJump do
			self.loopJumps[#self.loopJumps + 1] = { type = "break", label = Other }
		end
		return
	end
	local ContinueStatement = ExtractStatContinue(Stat.thenbody)
	if not Stat.elsebody and ContinueStatement and not self:AreLocalsCaptured(Loop.localOffsetContinue) then
		if not Loop.continueUsed then
			Loop.continueUsed = ContinueStatement
		end
		local ElseJump = {}
		self:CompileConditionValue(Stat.condition, nil, ElseJump, true)
		for _, Other in ElseJump do
			self.loopJumps[#self.loopJumps + 1] = { type = "continue", label = Other }
		end
		return
	end
	local ElseJump = {}
	self:CompileConditionValue(Stat.condition, nil, ElseJump, false)
	self:CompileStat(Stat.thenbody)
	if Stat.elsebody and #ElseJump > 0 then
		if self:AlwaysTerminates(Stat.thenbody) then
			local ElseLabel = Block:EmitLabel()
			self:CompileStat(Stat.elsebody)
			self:PatchJumps(Stat, ElseJump, ElseLabel)
		else
			local ThenLabel = Block:EmitLabel()
			Block:EmitAD(Op.JUMP, 0, 0)
			local ElseLabel = Block:EmitLabel()
			self:CompileStat(Stat.elsebody)
			local EndLabel = Block:EmitLabel()
			self:PatchJumps(Stat, ElseJump, ElseLabel)
			self:PatchJump(Stat, ThenLabel, EndLabel)
		end
	else
		local EndLabel = Block:EmitLabel()
		self:PatchJumps(Stat, ElseJump, EndLabel)
	end
end

function Compiler:PushLoop()
	local Count = #self.localStack
	self.loops[#self.loops + 1] = { localOffset = Count, localOffsetContinue = Count }
	self.hasLoops = true
end

function Compiler:CompileStatWhile(Stat)
	local Block = self.b
	if self:IsConstantFalse(Stat.condition) then
		return
	end
	local OldJumps = #self.loopJumps
	self:PushLoop()
	local LoopLabel = Block:EmitLabel()
	local ElseJump = {}
	self:CompileConditionValue(Stat.condition, nil, ElseJump, false)
	self:CompileStat(Stat.body)
	local ContLabel = Block:EmitLabel()
	local BackLabel = Block:EmitLabel()
	self:SetDebugLine(Stat.condition)
	Block:EmitAD(Op.JUMPBACK, 0, 0)
	local EndLabel = Block:EmitLabel()
	self:PatchJump(Stat, BackLabel, LoopLabel)
	self:PatchJumps(Stat, ElseJump, EndLabel)
	self:PatchLoopJumps(Stat, OldJumps, EndLabel, ContLabel)
	for Index = #self.loopJumps, OldJumps + 1, -1 do
		self.loopJumps[Index] = nil
	end
	self.loops[#self.loops] = nil
end

function Compiler:CompileStatRepeat(Stat)
	local Block = self.b
	local OldJumps = #self.loopJumps
	local OldLocals = #self.localStack
	self:PushLoop()
	local Loop = self.loops[#self.loops]
	local LoopLabel = Block:EmitLabel()
	local Body = Stat.body
	local Rt = self.regTop
	local ContinueValidated = false
	local ConditionLocals = 0
	for _, Bs in Body.body do
		self:PopStatLocals(Body, Bs, OldLocals)
		self:CompileStat(Bs)
		if not Loop.continueUsed then
			Loop.localOffsetContinue = #self.localStack
		end
		if Loop.continueUsed and not ContinueValidated then
			ContinueValidated = true
			ConditionLocals = #self.localStack
		end
	end
	if ContinueValidated then
		self:SetDebugLineEnd(Body.body[#Body.body])
		self:CloseLocals(ConditionLocals)
		self:PopLocals(ConditionLocals)
	end
	local ContLabel = Block:EmitLabel()
	local EndLabel
	self:SetDebugLine(Stat.condition)
	if self:IsConstantTrue(Stat.condition) then
		self:CloseLocals(OldLocals)
		EndLabel = Block:EmitLabel()
	else
		local SkipJump = {}
		self:CompileConditionValue(Stat.condition, nil, SkipJump, true)
		self:CloseLocals(OldLocals)
		local BackLabel = Block:EmitLabel()
		Block:EmitAD(Op.JUMPBACK, 0, 0)
		local SkipLabel = Block:EmitLabel()
		self:CloseLocals(OldLocals)
		EndLabel = Block:EmitLabel()
		self:PatchJump(Stat, BackLabel, LoopLabel)
		self:PatchJumps(Stat, SkipJump, SkipLabel)
	end
	self:PopLocals(OldLocals)
	self:PatchLoopJumps(Stat, OldJumps, EndLabel, ContLabel)
	for Index = #self.loopJumps, OldJumps + 1, -1 do
		self.loopJumps[Index] = nil
	end
	self.loops[#self.loops] = nil
	self.regTop = Rt
end

function Compiler:CompileStatReturn(Stat)
	if #Stat.list >= 255 then
		Raise(Stat.line, "Exceeded return count limit; simplify the code to compile")
	end
	local Block = self.b
	local Rt = self.regTop
	local List = Stat.list
	local Temp = 0
	local Consecutive = false
	local MultRet = false

	local First = #List > 0 and self:GetExprLocalReg(List[1]) or -1
	if First >= 0 then
		Temp = First
		Consecutive = true
		for Index = 2, #List do
			if self:GetExprLocalReg(List[Index]) ~= Temp + Index - 1 then
				Consecutive = false
				break
			end
		end
	end

	if not Consecutive and #List > 1 then
		local AllLocals = true
		for _, Expr in List do
			if self:GetExprLocalReg(Expr) == -1 then
				AllLocals = false
			end
		end
		if AllLocals then
			local Base = self:GetExprLocalReg(List[1])
			local Prefix = 1
			while Prefix < #List and self:GetExprLocalReg(List[Prefix + 1]) == Base + Prefix do
				Prefix += 1
			end
			if Base + Prefix == self.regTop then
				self:AllocReg(Stat, #List - Prefix)
				for Index = Prefix, #List - 1 do
					Block:EmitABC(Op.MOVE, Base + Index, self:GetExprLocalReg(List[Index + 1]), 0)
				end
				Temp = Base
				Consecutive = true
			end
		end
	end
	if not Consecutive and #List == 1 and not self:IsExprMultRet(List[1]) then
		Temp = self:AllocReg(Stat, 1)
		Temp = self:CompileExprAutoTemp(List[1], Temp)
	elseif not Consecutive and #List > 0 then
		Temp = self:AllocReg(Stat, #List)
		for Index, Expr in List do
			if Index == #List then
				MultRet = self:CompileExprTempMultRet(Expr, Temp + Index - 1)
			else
				self:CompileExprTempTop(Expr, Temp + Index - 1)
			end
		end
	end
	self:CloseLocals(0)
	if MultRet then
		self.hasMultiRet = true
	end
	Block:EmitABC(Op.RETURN, Temp, MultRet and 0 or #List + 1, 0)
	self.regTop = Rt
end

function Compiler:AreLocalsRedundant(Stat)
	if #Stat.values > #Stat.vars then
		return false
	end
	for _, Local in Stat.vars do
		local Value = self.variables[Local]
		if not Value or not Value.constant then
			return false
		end
	end
	return true
end

function Compiler:CompileStatLocal(Stat)
	local Rt = self.regTop
	if self.opt >= 1 and self.dbg <= 1 and self:AreLocalsRedundant(Stat) then
		return
	end
	if self.opt >= 1 and #Stat.vars == 1 and #Stat.values == 1 then
		local Re = Unwrap(Stat.values[1])
		if Re.k == "Local" then
			local Lv = self.variables[Stat.vars[1]]
			local Rv = self.variables[Re["local"]]
			local Reg = self:GetExprLocalReg(Re)
			if Reg >= 0 and (not Lv or not Lv.written) and (not Rv or not Rv.written) then
				self:PushLocal(Stat.vars[1], Reg)
				return
			end
		end
		local Frame = self.inlineFrames[#self.inlineFrames]
		if Frame and Frame.resultLocal == Stat.vars[1] then
			self:CompileExprTemp(Stat.values[1], Frame.target)
			self:PushLocal(Stat.vars[1], Frame.target)
			return
		end
		local Target = self:TryReuseLocalReg(Stat.vars[1])
		if Target then
			self:CompileExprTemp(Stat.values[1], Target)
			self:PushLocal(Stat.vars[1], Target)
			return
		end
	end
	local Vars = self:AllocReg(Stat, #Stat.vars)
	self:CompileExprListTemp(Stat.values, Vars, #Stat.vars, true)
	for Index, Local in Stat.vars do
		self:PushLocal(Local, Vars + Index - 1)
	end
	if self.regTop < Rt then
		self.regTop = Rt
	end
end

function Compiler:CompileStatFor(Stat)
	local Block = self.b
	if
		self.opt >= 2
		and self:IsConstant(Stat.from)
		and self:IsConstant(Stat.to)
		and (not Stat.step or self:IsConstant(Stat.step))
	then
		if self:TryCompileUnrolledFor(Stat) then
			return
		end
	end
	local Rt = self.regTop
	local OldLocals = #self.localStack
	local OldJumps = #self.loopJumps
	self:PushLoop()
	local Regs = self:AllocReg(Stat, 3)
	local Varreg = Regs + 2
	local Value = self.variables[Stat.var]
	if Value and Value.written then
		Varreg = self:AllocReg(Stat, 1)
	end
	self:CompileExprTemp(Stat.from, Regs + 2)
	self:CompileExprTemp(Stat.to, Regs + 0)
	if Stat.step then
		self:CompileExprTemp(Stat.step, Regs + 1)
	else
		Block:EmitABC(Op.LOADN, Regs + 1, 1, 0)
	end
	local ForLabel = Block:EmitLabel()
	Block:EmitAD(Op.FORNPREP, Regs, 0)
	local LoopLabel = Block:EmitLabel()
	if Varreg ~= Regs + 2 then
		Block:EmitABC(Op.MOVE, Varreg, Regs + 2, 0)
	end
	self:PushLocal(Stat.var, Varreg)
	self:CompileStat(Stat.body)
	self:CloseLocals(OldLocals)
	self:PopLocals(OldLocals)
	self:SetDebugLine(Stat)
	local ContLabel = Block:EmitLabel()
	local BackLabel = Block:EmitLabel()
	Block:EmitAD(Op.FORNLOOP, Regs, 0)
	local EndLabel = Block:EmitLabel()
	self:PatchJump(Stat, ForLabel, EndLabel)
	self:PatchJump(Stat, BackLabel, LoopLabel)
	self:PatchLoopJumps(Stat, OldJumps, EndLabel, ContLabel)
	for Index = #self.loopJumps, OldJumps + 1, -1 do
		self.loopJumps[Index] = nil
	end
	self.loops[#self.loops] = nil
	self.regTop = Rt
end

function Compiler:CompileStatForIn(Stat)
	local Block = self.b
	local Rt = self.regTop
	local OldLocals = #self.localStack
	local OldJumps = #self.loopJumps
	self:PushLoop()
	local Regs = self:AllocReg(Stat, 3)
	self:CompileExprListTemp(Stat.values, Regs, 3, true)
	local Vars = self:AllocReg(Stat, cmathmax(#Stat.vars, 2))
	local SkipOp = Op.FORGPREP
	if self.opt >= 1 and #Stat.vars <= 2 then
		if #Stat.values == 1 and Stat.values[1].k == "Call" then
			local Object, Method = self:GetBuiltin(Stat.values[1].func)
			if not Object and Method == "ipairs" then
				SkipOp = Op.FORGPREP_INEXT
			elseif not Object and Method == "pairs" then
				SkipOp = Op.FORGPREP_NEXT
			end
		elseif #Stat.values == 2 and not self.getfenvUsed and not self.setfenvUsed then
			local Object, Method = self:GetBuiltin(Stat.values[1])
			if not Object and Method == "next" then
				SkipOp = Op.FORGPREP_NEXT
			end
		end
	end
	local SkipLabel = Block:EmitLabel()
	Block:EmitAD(SkipOp, Regs, 0)
	local LoopLabel = Block:EmitLabel()
	for Index, Local in Stat.vars do
		self:PushLocal(Local, Vars + Index - 1)
	end
	self:CompileStat(Stat.body)
	self:CloseLocals(OldLocals)
	self:PopLocals(OldLocals)
	self:SetDebugLine(Stat)
	local ContLabel = Block:EmitLabel()
	local BackLabel = Block:EmitLabel()
	Block:EmitAD(Op.FORGLOOP, Regs, 0)
	Block:EmitAux((SkipOp == Op.FORGPREP_INEXT and 2147483648 or 0) + #Stat.vars)
	local EndLabel = Block:EmitLabel()
	self:PatchJump(Stat, SkipLabel, BackLabel)
	self:PatchJump(Stat, BackLabel, LoopLabel)
	self:PatchLoopJumps(Stat, OldJumps, EndLabel, ContLabel)
	for Index = #self.loopJumps, OldJumps + 1, -1 do
		self.loopJumps[Index] = nil
	end
	self.loops[#self.loops] = nil
	self.regTop = Rt
end

function Compiler:VisitLocals(Node, Func)
	if Node.k == "Local" then
		Func(Node)
	end
	ForEachChild(Node, function(Item)
		self:VisitLocals(Item, Func)
	end)
end

function Compiler:ResolveAssignConflicts(Stat, Vars, Values)
	local Conflict, Assigned = {}, {}
	local function Visit(Node)
		self:VisitLocals(Node, function(Count)
			local Reg = self:GetExprLocalReg(Count)
			if Reg >= 0 and Assigned[Reg] then
				Conflict[Reg] = true
			end
		end)
	end
	for Index, Var in Vars do
		local Li = Var.lvalue
		if Li.kind == "local" then
			if Values[Index] then
				Visit(Values[Index])
			end
			Assigned[Li.reg] = true
		end
	end
	for Index, Var in Vars do
		if Var.lvalue.kind ~= "local" and Values[Index] then
			Visit(Values[Index])
		end
	end
	for Index = #Vars + 1, #Values do
		Visit(Values[Index])
	end
	for _, Var in Vars do
		local Li = Var.lvalue
		if (Li.kind == "indexname" or Li.kind == "indexnumber" or Li.kind == "indexexpr") and Assigned[Li.reg] then
			Conflict[Li.reg] = true
		end
		if Li.kind == "indexexpr" and Assigned[Li.index] then
			Conflict[Li.index] = true
		end
	end
	for _, Var in Vars do
		local Li = Var.lvalue
		if Li.kind == "local" and Conflict[Li.reg] then
			Var.conflictReg = self:AllocReg(Stat, 1)
		end
	end
end

function Compiler:CompileStatAssign(Stat)
	local Rt = self.regTop
	local Block = self.b
	if #Stat.vars == 1 and #Stat.values == 1 then
		local Var = self:CompileLValue(Stat.vars[1])
		if Var.kind == "local" then
			self:CompileExpr(Stat.values[1], Var.reg)
		else
			local Reg = self:CompileExprAuto(Stat.values[1])
			self:SetDebugLine(Stat.vars[1])
			self:CompileAssign(Var, Reg)
		end
		self.regTop = Rt
		return
	end
	local Vars = {}
	for Index, Value in Stat.vars do
		Vars[Index] = { lvalue = self:CompileLValue(Value) }
	end
	self:ResolveAssignConflicts(Stat, Vars, Stat.values)
	local Nv, Nvals = #Stat.vars, #Stat.values
	for Index = 1, cmathmin(Nv, Nvals) do
		local Item = Stat.values[Index]
		if Index == Nvals and Nv > Nvals then
			local Rest = Nv - Nvals + 1
			local Temp = self:AllocReg(Stat, Rest)
			self:CompileExprTempN(Item, Temp, Rest, true)
			for Other = Index, Nv do
				Vars[Other].valueReg = Temp + (Other - Index)
			end
		else
			local Var = Vars[Index]
			if Var.lvalue.kind == "local" then
				Var.valueReg = Var.conflictReg or Var.lvalue.reg
				self:CompileExpr(Item, Var.valueReg)
			else
				Var.valueReg = self:CompileExprAuto(Item)
			end
		end
	end
	for Index = Nv + 1, Nvals do
		self:CompileExprSide(Stat.values[Index])
	end
	for _, Var in Vars do
		if Var.lvalue.kind ~= "local" then
			self:SetDebugLine(Var.lvalue.line)
			self:CompileAssign(Var.lvalue, Var.valueReg)
		end
	end
	for _, Var in Vars do
		if Var.lvalue.kind == "local" and Var.valueReg ~= Var.lvalue.reg then
			Block:EmitABC(Op.MOVE, Var.lvalue.reg, Var.valueReg, 0)
		end
	end
	self.regTop = Rt
end

function Compiler:CompileStatCompoundAssign(Stat)
	local Rt = self.regTop
	local Block = self.b
	local Var = self:CompileLValue(Stat.var)
	local Target = Var.kind == "local" and Var.reg or self:AllocReg(Stat, 1)
	local Op2 = Stat.op
	if Arith[Op2] then
		if Op2 == "FloorDiv" and self.version < 4 then
			Raise(Stat.line, "Floor division requires bytecode version 4 or newer")
		end
		if Var.kind ~= "local" then
			self:CompileLValueUse(Var, Target, false)
		end
		local Rc = self:GetConstantNumber(Stat.value)
		if Rc >= 0 and Rc <= 255 then
			Block:EmitABC(Op[Arithk[Op2]], Target, Target, Rc)
		else
			local Rr = self:CompileExprAuto(Stat.value)
			Block:EmitABC(Op[Arith[Op2]], Target, Target, Rr)
		end
	else
		local Args = { Stat.value }
		UnrollConcats(Args)
		local Regs = self:AllocReg(Stat, 1 + #Args)
		self:CompileLValueUse(Var, Regs, false)
		for Index, First in Args do
			self:CompileExprTempTop(First, Regs + Index)
		end
		Block:EmitABC(Op.CONCAT, Target, Regs, Regs + #Args)
	end
	if Var.kind ~= "local" then
		self:CompileAssign(Var, Target)
	end
	self.regTop = Rt
end

function Compiler:CompileStatFunction(Stat)
	local Reg = self:GetExprLocalReg(Stat.name)
	if Reg >= 0 then
		self:CompileExpr(Stat.func, Reg)
		return
	end
	local Rt = self.regTop
	Reg = self:AllocReg(Stat, 1)
	self:CompileExprTemp(Stat.func, Reg)
	local Var = self:CompileLValue(Stat.name)
	self:CompileAssign(Var, Reg)
	self.regTop = Rt
end

function Compiler:CompileStat(Node)
	self:SetDebugLine(Node)
	local Key = Node.k
	local Block = self.b
	if self.cov >= 1 and Key ~= "Block" and Key ~= "TypeAlias" then
		Block:EmitABC(Op.COVERAGE, 0, 0, 0)
	end
	if Key == "Block" then
		local Rt = self.regTop
		local OldLocals = #self.localStack
		local TerminatesEarly = false
		for _, Str in Node.body do
			self:PopStatLocals(Node, Str, 0)
			self:CompileStat(Str)
			if self:AlwaysTerminates(Str) then
				TerminatesEarly = true
				break
			end
		end
		if not TerminatesEarly then
			self:CloseLocals(OldLocals)
		end
		self:PopLocals(OldLocals)
		self.regTop = Rt
	elseif Key == "If" then
		self:CompileStatIf(Node)
	elseif Key == "While" then
		self:CompileStatWhile(Node)
	elseif Key == "Repeat" then
		self:CompileStatRepeat(Node)
	elseif Key == "Break" then
		local Loop = self.loops[#self.loops]
		self:CloseLocals(Loop.localOffset)
		local Label = Block:EmitLabel()
		Block:EmitAD(Op.JUMP, 0, 0)
		self.loopJumps[#self.loopJumps + 1] = { type = "break", label = Label }
	elseif Key == "Continue" then
		local Loop = self.loops[#self.loops]
		if not Loop.continueUsed then
			Loop.continueUsed = Node
		end
		self:CloseLocals(Loop.localOffsetContinue)
		local Label = Block:EmitLabel()
		Block:EmitAD(Op.JUMP, 0, 0)
		self.loopJumps[#self.loopJumps + 1] = { type = "continue", label = Label }
	elseif Key == "Return" then
		if self.opt >= 2 and #self.inlineFrames > 0 then
			self:CompileInlineReturn(Node)
		else
			self:CompileStatReturn(Node)
		end
	elseif Key == "ExprStat" then
		if Node.expr.k == "Call" then
			self:CompileExprCall(Node.expr, self.regTop, 0)
		else
			self:CompileExprSide(Node.expr)
		end
	elseif Key == "LocalStat" then
		self:CompileStatLocal(Node)
	elseif Key == "For" then
		self:CompileStatFor(Node)
	elseif Key == "ForIn" then
		self:CompileStatForIn(Node)
	elseif Key == "Assign" then
		self:CompileStatAssign(Node)
	elseif Key == "CompoundAssign" then
		self:CompileStatCompoundAssign(Node)
	elseif Key == "FunctionStat" then
		self:CompileStatFunction(Node)
	elseif Key == "LocalFunction" then
		local Var = self:TryReuseLocalReg(Node.name) or self:AllocReg(Node, 1)
		self:PushLocal(Node.name, Var)
		self:CompileExprFunction(Node.func, Var)
		self.locals[Node.name].debugpc = Block:GetDebugPC()
	elseif Key == "TypeAlias" then
		return
	else
		Raise(Node.line, "Unknown statement type %s", ctostring(Key))
	end
end

function Compiler:CompileFunction(Func, InitialFlags)
	local Block = self.b
	self.curFunc = Func
	local Nself = Func.self and 1 or 0
	local Numparams = #Func.args + Nself
	local Fid = Block:BeginFunction(Numparams, Func.vararg)
	self:SetDebugLine(Func)
	if Func.vararg then
		Block:EmitABC(Op.PREPVARARGS, Numparams, 0, 0)
	end
	local Args = self:AllocReg(Func, Numparams)
	if Func.self then
		self:PushLocal(Func.self, Args)
	end
	for Index, First in Func.args do
		self:PushLocal(First, Args + Nself + Index - 1)
	end
	self.argCount = #self.localStack
	local Body = Func.body
	local TerminatesEarly = false
	for _, Str in Body.body do
		self:PopStatLocals(Body, Str, 0)
		self:CompileStat(Str)
		if self:AlwaysTerminates(Str) then
			TerminatesEarly = true
			break
		end
	end
	if not TerminatesEarly then
		self:SetDebugLineEnd(Body)
		self:CloseLocals(0)
		Block:EmitABC(Op.RETURN, 0, 1, 0)
	end
	Block:SetDebugFunctionLineDefined(Func.line)
	if self.dbg >= 1 and Func.debugname then
		Block:SetDebugFunctionName(Func.debugname)
	end
	if self.dbg >= 2 and #self.upvals > 0 then
		for _, Upval in self.upvals do
			Block:PushDebugUpval(Upval.name)
		end
	end
	if self.opt >= 1 then
		Block:FoldJumps()
	end
	if not Block:ExpandJumps() then
		Raise(Func.line, "Exceeded jump distance limit; simplify the code to compile")
	end
	self:PopLocals(0)
	local Flags = InitialFlags or 0
	if Func.functionDepth == 0 and not self.hasLoops then
		Flags = cbit32bor(Flags, 2)
	end
	if Func.hasNative then
		Flags = cbit32bor(Flags, 4)
	end
	local Upvals = self.upvals
	local CostBytes, CostLanes
	if not self.hasMultiRet and not self.getfenvUsed and not self.setfenvUsed and #Upvals == 0 then
		Flags = cbit32bor(Flags, 8)
		CostBytes, CostLanes = self:ModelCostPacked(Func.body, Func.args)
	end
	Block:EndFunction(self.stackSize, #Upvals, Flags, CostBytes)
	local Info = { id = Fid, upvals = Upvals }
	if self.opt >= 2 and not Func.vararg and not Func.self and not self.getfenvUsed and not self.setfenvUsed then
		Info.canInline = true
		Info.stackSize = self.stackSize
		Info.cost = self:ModelCost(Func.body, {})
		if not CostLanes then
			CostLanes = cselect(2, self:ModelCostPacked(Func.body, Func.args))
		end
		Info.costLanes = CostLanes

		if self:AlwaysTerminates(Func.body) then
			local Rv = self:AnalyzeReturns(Func)
			Info.returnsOne = Rv.returnsOne
			Info.returnKind = Rv.kind
			Info.returnLocal = Rv["local"]
			if Rv["local"] then
				local Lc = self.locals[Rv["local"]]
				if Lc and Lc.captured then
					Info.returnLocalCaptured = true
				end
			end
		end
	end
	self.functions[Func] = Info
	self.upvals = {}
	self.stackSize = 0
	self.regTop = 0
	self.hasLoops = false
	self.hasMultiRet = false
	self.loops = {}
	self.loopJumps = {}
	return Fid, Flags
end

local function TripCount(From, To, Step)
	local function Fits(Value)
		return Value >= -32768 and Value <= 32767 and Value == cmathfloor(Value)
	end
	if not (Fits(From) and Fits(To) and Fits(Step)) or Step == 0 then
		return -1
	end
	if (Step < 0 and To > From) or (Step > 0 and To < From) then
		return 0
	end
	return cmathfloor((To - From) / Step) + 1
end

function Compiler:TryCompileUnrolledFor(Stat)
	local Fromc = self.constants[Stat.from]
	local Toc = self.constants[Stat.to]
	local Stepc = Stat.step and self.constants[Stat.step] or { t = "number", v = 1 }
	if Fromc.t ~= "number" or Toc.t ~= "number" or Stepc.t ~= "number" then
		return false
	end
	local Count = TripCount(Fromc.v, Toc.v, Stepc.v)
	if Count < 0 then
		return false
	end
	if Count == 0 then
		return true
	end
	if Count > 25 then
		return false
	end
	local Lv = self.variables[Stat.var]
	if Lv and Lv.written then
		return false
	end
	local Unrolled = self:ModelCost(Stat.body, { [Stat.var] = true }) * Count
	local Baseline = (self:ModelCost(Stat.body, {}) + 1) * Count
	local Profit = Unrolled == 0 and 300 or cmathmin(300, cmathfloor(100 * Baseline / Unrolled))
	local Threshold = cmathfloor(25 * Profit / 100)
	if Unrolled > Threshold then
		return false
	end
	self:CompileUnrolledFor(Stat, Count, Fromc.v, Stepc.v)
	return true
end

function Compiler:CompileUnrolledFor(Stat, Count, From, Step)
	local Block = self.b
	local Var = Stat.var
	local Rt = self.regTop
	local OldLocals = #self.localStack
	local OldJumps = #self.loopJumps
	self.loops[#self.loops + 1] = { localOffset = OldLocals, localOffsetContinue = OldLocals }
	local Log = {}
	local PrevLog = self.changeLog
	self.changeLog = Log
	for Iv = 0, Count - 1 do
		Log[#Log + 1] = { self.locstants, Var, self.locstants[Var] }
		self.locstants[Var] = { t = "number", v = From + Iv * Step }
		self:FoldStat(Stat)
		local IterJumps = #self.loopJumps
		self:CompileStat(Stat.body)
		local ContLabel = Block:EmitLabel()
		for Index = IterJumps + 1, #self.loopJumps do
			if self.loopJumps[Index].type == "continue" then
				self:PatchJump(Stat, self.loopJumps[Index].label, ContLabel)
			end
		end
	end
	local EndLabel = Block:EmitLabel()
	for Index = OldJumps + 1, #self.loopJumps do
		if self.loopJumps[Index].type == "break" then
			self:PatchJump(Stat, self.loopJumps[Index].label, EndLabel)
		end
	end
	for Index = #self.loopJumps, OldJumps + 1, -1 do
		self.loopJumps[Index] = nil
	end
	self.loops[#self.loops] = nil
	self.changeLog = PrevLog
	self:UndoLog(Log)
	self.regTop = Rt
end

function Compiler:CompileInlineReturn(Stat)
	self:SetDebugLine(Stat)
	local Frame = self.inlineFrames[#self.inlineFrames]
	self:CompileExprListTemp(Stat.list, Frame.target, Frame.targetCount, false)
	self:CloseLocals(Frame.localOffset)
	local Label = self.b:EmitLabel()
	self.b:EmitAD(Op.JUMP, 0, 0)
	Frame.returnJumps[#Frame.returnJumps + 1] = Label
end

function Compiler:TryCompileInlinedCall(Expr, Func, Target, TargetCount, MultRet)
	local Fi = self.functions[Func]
	if self.regTop > 128 or Fi.stackSize > 32 then
		return false
	end
	if #self.inlineFrames >= 5 then
		return false
	end
	for _, Frame in self.inlineFrames do
		if Frame.func == Func then
			return false
		end
	end
	if MultRet then
		return false
	end
	local Nparams, Nargs = #Func.args, #Expr.args
	local Varc = {}
	local HasConstant = false
	for Index = 1, cmathmin(Nparams, Nargs, 8) do
		if self:IsConstant(Expr.args[Index]) then
			Varc[Index] = true
			HasConstant = true
		end
	end
	if Nargs ~= 0 and not self:IsExprMultRet(Expr.args[Nargs]) then
		for Index = Nargs + 1, cmathmin(Nparams, 8) do
			Varc[Index] = true
			HasConstant = true
		end
	end
	local CallLanes = Fi.costLanes
	if HasConstant then
		local Log = {}
		local PrevLog = self.changeLog
		self.changeLog = Log
		for Index, Var in Func.args do
			local Value = self.variables[Var]
			if not (Value and Value.written) then
				local Arg = Expr.args[Index]
				local Item
				if not Arg then
					Item = { t = "nil" }
				else
					Item = self.constants[Arg]
				end
				if Item and not (Index == Nargs and Nparams > Nargs and self:IsExprMultRet(Arg)) then
					Log[#Log + 1] = { self.locstants, Var, self.locstants[Var] }
					self.locstants[Var] = Item
				end
			end
		end
		self:FoldStat(Func.body)
		CallLanes = cselect(2, self:ModelCostPacked(Func.body, Func.args))
		self.changeLog = PrevLog
		self:UndoLog(Log)
	end
	local InlinedCost = ComputeCost(CallLanes, Varc, cmathmin(Nparams, 8))
	local Baseline = ComputeCost(Fi.costLanes, nil, 0) + 3
	local Profit = InlinedCost == 0 and 300 or cmathmin(300, cmathfloor(100 * Baseline / InlinedCost))
	local Threshold = cmathfloor(25 * Profit / 100)
	local IsIife = Unwrap(Expr.func).k == "Function"
	if InlinedCost > Threshold and not IsIife then
		return false
	end
	self:CompileInlinedCall(Expr, Func, Target, TargetCount)
	return true
end

function Compiler:CompileInlinedCall(Expr, Func, Target, TargetCount)
	local Block = self.b
	local Rt = self.regTop
	local OldLocals = #self.localStack
	local Nparams, Nargs = #Func.args, #Expr.args
	local Fi = self.functions[Func]

	local NoTargetMoveElision = Fi.returnLocalCaptured or TargetCount == 0 or self.regCaptured[Target]
	local Args = {}
	for Index, Var in Func.args do
		local Arg = Expr.args[Index]
		local Value = self.variables[Var]
		local CanUseParameterTarget = Fi.returnKind == "Parameter" and Fi.returnLocal == Var and not NoTargetMoveElision
		if Index == Nargs and Nparams > Nargs and self:IsExprMultRet(Arg) then
			local Tail = Nparams - Nargs + 1
			local Reg = self:AllocReg(Arg, Tail)
			if Arg.k == "Call" then
				self:CompileExprCall(Arg, Reg, Tail, true)
			else
				self:CompileExprVarargs(Arg, Reg, Tail)
			end
			for Other = Index, Nparams do
				Args[#Args + 1] = { var = Func.args[Other], reg = Reg + (Other - Index) }
			end
			break
		elseif Value and Value.written then
			if CanUseParameterTarget and not self:IsRegisterUsedInCallArguments(Expr, Arg, Index, Target) then
				if Arg then
					self:CompileExprTemp(Arg, Target)
				else
					Block:EmitABC(Op.LOADNIL, Target, 0, 0)
				end
				Args[#Args + 1] = { var = Var, reg = Target }
			else
				local Reg = self:AllocReg(Arg or Expr, 1)
				if Arg then
					self:CompileExprTemp(Arg, Reg)
				else
					Block:EmitABC(Op.LOADNIL, Reg, 0, 0)
				end
				Args[#Args + 1] = { var = Var, reg = Reg }
			end
		elseif not Arg then
			Args[#Args + 1] = { var = Var, value = { t = "nil" } }
		elseif self.constants[Arg] then
			Args[#Args + 1] = { var = Var, value = self.constants[Arg] }
		else
			local Le = Unwrap(Arg)
			local Lv = Le.k == "Local" and self.variables[Le["local"]] or nil
			local Reg = Le.k == "Local" and self:GetExprLocalReg(Le) or -1
			if Reg >= 0 and (not Lv or not Lv.written) then
				Args[#Args + 1] = { var = Var, reg = Reg, init = Lv and Lv.init }
			elseif CanUseParameterTarget and not self:IsRegisterUsedInCallArguments(Expr, Arg, Index, Target) then
				self:CompileExprTemp(Arg, Target)
				Args[#Args + 1] = { var = Var, reg = Target }
			else
				local Temp = self:AllocReg(Arg, 1)
				Temp = self:CompileExprAutoTemp(Arg, Temp, Target)
				Args[#Args + 1] = { var = Var, reg = Temp, init = Arg }
			end
		end
	end
	for Index = Nparams + 1, Nargs do
		self:CompileExprSide(Expr.args[Index])
	end
	for _, First in Args do
		if First.value then
			self.locstants[First.var] = First.value
		else
			self:PushLocal(First.var, First.reg)
			if First.init then
				local Vv = self:GetVar(First.var)
				Vv.init = First.init
			end
		end
	end
	local ResultLocal = (Fi.returnKind == "Local" and not NoTargetMoveElision) and Fi.returnLocal or nil
	local Frame = {
		func = Func,
		localOffset = OldLocals,
		target = Target,
		targetCount = TargetCount,
		returnJumps = {},
		resultLocal = ResultLocal,
	}
	self.inlineFrames[#self.inlineFrames + 1] = Frame
	local Log = {}
	local PrevLog = self.changeLog
	self.changeLog = Log
	self:FoldStat(Func.body)
	local TerminatesEarly = false
	for _, St in Func.body.body do
		self:PopStatLocals(Func.body, St, OldLocals)
		self:CompileStat(St)
		if self:AlwaysTerminates(St) then
			TerminatesEarly = true
			local Last = Frame.returnJumps[#Frame.returnJumps]
			if Last and Last == Block:EmitLabel() - 1 then
				Block:UndoEmit()
				Frame.returnJumps[#Frame.returnJumps] = nil
			end
			break
		end
	end
	if not TerminatesEarly then
		for Index = 0, TargetCount - 1 do
			Block:EmitABC(Op.LOADNIL, Target + Index, 0, 0)
		end
		self:CloseLocals(OldLocals)
	end
	self:PopLocals(OldLocals)
	local ReturnLabel = Block:EmitLabel()
	self:PatchJumps(Expr, Frame.returnJumps, ReturnLabel)
	self.inlineFrames[#self.inlineFrames] = nil
	for _, Var in Func.args do
		self.locstants[Var] = nil
		local Vv = self.variables[Var]
		if Vv then
			Vv.init = nil
		end
	end
	self.changeLog = PrevLog
	self:UndoLog(Log)
	self.regTop = Rt
end

function Compiler:AnalyzeReturns(Func)
	local St = { returnsOne = true, kind = "None", ["local"] = nil }
	local IsParam = {}
	for _, First in Func.args do
		IsParam[First] = true
	end
	local function Visit(Node)
		local Key = Node.k
		if Key == "Return" then
			local List = Node.list
			if #List == 1 and not self:IsExprMultRet(List[1]) then
				local Expr = List[1]
				while Expr.k == "Group" or Expr.k == "Assert" do
					Expr = Expr.expr
				end
				if Expr.k == "Local" then
					local Kind, Local = "Local", Expr["local"]
					if IsParam[Local] then
						Kind = "Parameter"
					end
					if Expr.upvalue then
						Kind, Local = "Expression", nil
					end
					if St.kind == "None" then
						St.kind, St["local"] = Kind, Local
					elseif St.kind ~= Kind or St["local"] ~= Local then
						St.kind, St["local"] = "Unknown", nil
					end
				else
					if St.kind == "None" then
						St.kind = "Expression"
					elseif St.kind ~= "Expression" then
						St.kind, St["local"] = "Unknown", nil
					end
				end
			else
				St.returnsOne, St.kind, St["local"] = false, "Unknown", nil
			end
		elseif Key == "Block" then
			for _, Item in Node.body do
				Visit(Item)
			end
		elseif Key == "If" then
			Visit(Node.thenbody)
			if Node.elsebody then
				Visit(Node.elsebody)
			end
		elseif Key == "While" or Key == "Repeat" or Key == "For" or Key == "ForIn" then
			Visit(Node.body)
		end
	end
	Visit(Func.body)
	return St
end

function Compiler:IsRegisterUsedInCallArguments(Expr, Arg, StartArg, Reg)
	local Used = false
	local function Visit(Node)
		if Used then
			return
		end
		if Node.k == "Local" then
			local Local = self.locals[Node["local"]]
			if Local and Local.allocated and Local.reg == Reg then
				Used = true
			end
			return
		end
		ForEachChild(Node, Visit)
	end

	if Arg and self:GetExprLocalReg(Arg) ~= Reg then
		Visit(Expr.args[StartArg])
	end
	for Index = StartArg + 1, #Expr.args do
		if Used then
			break
		end
		Visit(Expr.args[Index])
	end
	return Used
end

function Compiler:ReturnsOneVisit(Node)
	if Node.k == "Return" then
		return #Node.list == 1 and not self:IsExprMultRet(Node.list[1])
	elseif Node.k == "Function" then
		return true
	end
	local Ok = true
	ForEachChild(Node, function(Item)
		if Ok and not self:ReturnsOneVisit(Item) then
			Ok = false
		end
	end)
	return Ok
end

return true
end)()

modules["CompilerEntry"] = (function()
local Analysis = modules["Analysis"]
local AstUtils = modules["AstUtils"]
local Builder = modules["Builder"]
local CompilerConstants = modules["CompilerConstants"]
local Disassembler = modules["Disassembler"]
local Lexer = modules["Lexer"]
local Parser = modules["Parser"]

local NewCompiler = Analysis.NewCompiler
local CollectFunctions = AstUtils.CollectFunctions
local ForEachChild = AstUtils.ForEachChild
local Op = CompilerConstants.Op

local Oplen = {}

for _, Count in
	{
		"GETGLOBAL",
		"SETGLOBAL",
		"GETIMPORT",
		"GETTABLEKS",
		"SETTABLEKS",
		"NAMECALL",
		"JUMPIFEQ",
		"JUMPIFLE",
		"JUMPIFLT",
		"JUMPIFNOTEQ",
		"JUMPIFNOTLE",
		"JUMPIFNOTLT",
		"NEWTABLE",
		"SETLIST",
		"FORGLOOP",
		"LOADKX",
		"FASTCALL2",
		"FASTCALL2K",
		"FASTCALL3",
		"JUMPXEQKNIL",
		"JUMPXEQKB",
		"JUMPXEQKN",
		"JUMPXEQKS",
		"CALLFB",
	}
do
	Oplen[Op[Count]] = 2
end

local function CompileOrThrow(Source, Options)
	Options = Options or {}
	local OptLevel = Options.optimizationLevel
	if OptLevel == nil then
		OptLevel = 1
	end
	local DbgLevel = Options.debugLevel
	if DbgLevel == nil then
		DbgLevel = 1
	end
	local Root, Hot = Parser.Parse(Lexer.New(Source))
	local MainFlags = 0
	for _, Hash in Hot do
		local Count = Hash:match("^optimize%s+(%d)")
		if Count then
			OptLevel = tonumber(Count)
		elseif Hash == "native" then
			MainFlags = cbit32bor(MainFlags, 1)
			OptLevel = 2
		end
	end
	OptLevel = cmathclamp(OptLevel, 0, 2)
	local function HasNativeFunction(Node)
		if Node.k == "Function" and Node.hasNative then
			return true
		end
		local Found = false
		ForEachChild(Node, function(Item)
			if not Found and HasNativeFunction(Item) then
				Found = true
			end
		end)
		return Found
	end
	if HasNativeFunction(Root) then
		OptLevel = 2
	end
	DbgLevel = cmathclamp(DbgLevel, 0, 2)
	local Version = Options.bytecodeVersion or 6
	if Version < 3 or Version > 14 then
		error(":0: unsupported bytecode version " .. ctostring(Version), 0)
	end
	local Builder2 = Builder.New(Version)
	Builder2:SetOpLengths(Oplen)
	local Comp = NewCompiler(Builder2, {
		optimizationLevel = OptLevel,
		debugLevel = DbgLevel,
		mutableGlobals = Options.mutableGlobals,
		version = Version,
		coverageLevel = Options.coverageLevel,
	})
	Comp:TrackValues(Root)
	if OptLevel >= 1 then
		Comp:ScanFenv(Root)
	end
	if OptLevel >= 1 then
		Comp:AnalyzeBuiltins(Root)
		Comp:BuildTableConstantMap(Root)
		Comp:FoldStat(Root)
		Comp:PredictShapes(Root)
	end
	local Functions = {}
	CollectFunctions(Root, Functions)
	for _, Func in Functions do
		local _, Flags = Comp:CompileFunction(Func, 0)
		if cbit32band(Flags, 4) ~= 0 and cbit32band(MainFlags, 1) == 0 then
			MainFlags = cbit32bor(MainFlags, 4)
		end
	end
	local Main = {
		k = "Function",
		args = {},
		vararg = true,
		body = Root,
		functionDepth = 0,
		line = 1,
		eline = Root.eline,
		hasNative = false,
	}
	local MainId = Comp:CompileFunction(Main, MainFlags)
	Builder2:SetMainFunction(MainId)
	return Builder2:Finalize()
end

local LuauCompiler = {}

function LuauCompiler.Compile(Source, Options)
	local Ok, Result = pcall(CompileOrThrow, Source, Options)
	if Ok then
		return Result
	end
	return Builder.getError(ctostring(Result))
end

LuauCompiler.BytecodeVersion = 6
LuauCompiler._compileOrThrow = CompileOrThrow

function Disassembler.LuauToBytecode(Source, Options)
	assert(ctype(Source) == "string", "Disassembler.LuauToBytecode: expected string, got " .. ctype(Source))

	if not (Options and Options.ForcePort) then
		local Native = luau_compile or compilescript
		if Native then
			local Ok, Result = pcall(Native, Source)
			if not Ok then
				error("Disassembler.LuauToBytecode: native compiler failed: " .. ctostring(Result), 0)
			end
			if cstringbyte(Result, 1) == 0 then
				error("Disassembler.LuauToBytecode: " .. cstringsub(Result, 2), 0)
			end
			return Result
		end
	end

	return Disassembler.CompileLuau(Source, Options)
end

Disassembler.Compiler = LuauCompiler

return true
end)()

modules["Ir"] = (function()
local Keywords2 = {
	["and"] = 1,
	["break"] = 1,
	["do"] = 1,
	["else"] = 1,
	["elseif"] = 1,
	["end"] = 1,
	["false"] = 1,
	["for"] = 1,
	["function"] = 1,
	["if"] = 1,
	["in"] = 1,
	["local"] = 1,
	["nil"] = 1,
	["not"] = 1,
	["or"] = 1,
	["repeat"] = 1,
	["return"] = 1,
	["then"] = 1,
	["true"] = 1,
	["until"] = 1,
	["while"] = 1,
	["continue"] = 1,
	["goto"] = 1,
}

local IdentCache = {}

local function IsIdent(Str)
	if ctype(Str) ~= "string" then
		return false
	end
	local Item = IdentCache[Str]
	if Item == nil then
		Item = cstringmatch(Str, "^[%a_][%w_]*$") ~= nil and not Keywords2[Str]
		IdentCache[Str] = Item
	end
	return Item
end

local KtNil, KtBool, KtNum, KtStr, KtVector, KtInt, KtVectord = 0, 1, 2, 3, 7, 9, 11
local FmtNumber
local GFormats = {}

for Pos = 1, 17 do
	GFormats[Pos] = "%." .. Pos .. "g"
end

function FmtNumber(Value)
	if Value ~= Value then
		return "(0/0)"
	end
	if Value == math.huge then
		return "math.huge"
	end
	if Value == -math.huge then
		return "-math.huge"
	end
	if Value == cmathfloor(Value) and cmathabs(Value) < 1e15 then
		if Value == 0 and 1 / Value < 0 then
			return "-0"
		end
		return cstringformat("%d", Value)
	end
	for Pos = 1, 17 do
		local Str = cstringformat(GFormats[Pos], Value)
		if tonumber(Str) == Value then
			return Str
		end
	end
	return cstringformat("%.17g", Value)
end

local StringEscape = {}

for Block = 0, 255 do
	local Item = cstringchar(Block)
	if Block == 34 then
		StringEscape[Item] = '\\"'
	elseif Block == 92 then
		StringEscape[Item] = "\\\\"
	elseif Block == 10 then
		StringEscape[Item] = "\\n"
	elseif Block == 13 then
		StringEscape[Item] = "\\r"
	elseif Block == 9 then
		StringEscape[Item] = "\\t"
	elseif Block < 32 or Block == 127 or Block >= 128 then
		StringEscape[Item] = cstringformat("\\%03d", Block)
	end
end

local function FmtString(Str)
	if ctype(Str) == "string" and not cstringfind(Str, '[%c"\\\128-\255]') then
		return '"' .. Str .. '"'
	end
	local ValidUtf8 = utf8 and utf8.len(Str) ~= nil
	if #Str == 0 then
		return '""'
	end
	return '"' .. cstringgsub(Str, ValidUtf8 and '[%c"\\]' or '[%c"\\\128-\255]', StringEscape) .. '"'
end

local function Kn(Kind, Value)
	return { t = "K", kind = Kind, v = Value }
end

local KNil = function()
	return Kn("nil")
end

local function Kbool(Block)
	return Kn("bool", Block)
end

local function Knum(Value)
	return Kn("num", Value)
end

local function Kstr(Str)
	return Kn("str", Str)
end

local function Neg(Expr)
	if Expr.t == "Not" then
		return Expr.a
	end
	if Expr.t == "Cmp" then
		if Expr.op == "==" then
			return { t = "Cmp", op = "~=", a = Expr.a, b = Expr.b }
		end
		if Expr.op == "~=" then
			return { t = "Cmp", op = "==", a = Expr.a, b = Expr.b }
		end
	end
	if Expr.t == "K" then
		if Expr.kind == "bool" then
			return Kbool(not Expr.v)
		end
		if Expr.kind == "nil" then
			return Kbool(true)
		end
	end
	return { t = "Not", a = Expr }
end

local Cur = { refOpen = {} }

local function IsRefLive(Reg, Pc)
	local Set = Cur.refOpen[Reg]
	if not Set then
		return false
	end
	if Pc == nil then
		return true
	end
	return Set[Pc] == true
end

local ReadsOnly = { G = true, U = true, Idx = true, Bin = true, Cmp = true, Neg = true, Len = true, Concat = true }

local function UnsafeKey(Key)
	if Key.t ~= "K" then
		return true
	end
	if Key.kind == "nil" then
		return true
	end
	if Key.kind == "num" and Key.v ~= Key.v then
		return true
	end
	return false
end

local function OwnEffect(Expr)
	local Tag = Expr.t
	if Tag == "Call" or Tag == "MCall" then
		return true, true
	end
	if Tag == "Table" then
		local Items = Expr.items
		for Index = 1, #Items do
			local Key = Items[Index].k
			if Key and UnsafeKey(Key) then
				return true, true
			end
		end
		return false, false
	end
	if ReadsOnly[Tag] then
		return true, false
	end
	if Tag == "R" then
		local Ro = Cur.refOpen[Expr.r]
		if Ro ~= nil and (Expr.pc == nil or Ro[Expr.pc] == true) then
			return true, false
		end
	end
	return false, false
end

local function ForEachChild2(Expr, Callback, Node, Peer)
	local Tag = Expr.t
	local Item
	if Tag == "Idx" then
		Item = Expr.o
		if Item then
			Callback(Item, Node, Peer)
		end
		Item = Expr.k
		if Item then
			Callback(Item, Node, Peer)
		end
	elseif Tag == "Call" then
		Item = Expr.f
		if Item then
			Callback(Item, Node, Peer)
		end
		local First = Expr.a
		for Index = 1, #First do
			Item = First[Index]
			if Item then
				Callback(Item, Node, Peer)
			end
		end
	elseif Tag == "MCall" then
		Item = Expr.o
		if Item then
			Callback(Item, Node, Peer)
		end
		local First = Expr.a
		for Index = 1, #First do
			Item = First[Index]
			if Item then
				Callback(Item, Node, Peer)
			end
		end
	elseif Tag == "Bin" or Tag == "Cmp" or Tag == "And" or Tag == "Or" then
		Item = Expr.a
		if Item then
			Callback(Item, Node, Peer)
		end
		Item = Expr.b
		if Item then
			Callback(Item, Node, Peer)
		end
	elseif Tag == "Not" or Tag == "Neg" or Tag == "Len" then
		Item = Expr.a
		if Item then
			Callback(Item, Node, Peer)
		end
	elseif Tag == "Concat" then
		local Local = Expr.l
		for Index = 1, #Local do
			Item = Local[Index]
			if Item then
				Callback(Item, Node, Peer)
			end
		end
	elseif Tag == "Table" then
		local Items = Expr.items
		for Index = 1, #Items do
			local It = Items[Index]
			Item = It.k
			if Item then
				Callback(Item, Node, Peer)
			end
			Item = It.v
			if Item then
				Callback(Item, Node, Peer)
			end
		end
	elseif Tag == "IfElse" then
		Item = Expr.c
		if Item then
			Callback(Item, Node, Peer)
		end
		Item = Expr.a
		if Item then
			Callback(Item, Node, Peer)
		end
		Item = Expr.b
		if Item then
			Callback(Item, Node, Peer)
		end
	elseif Tag == "FNPrep" then
		local Ops = Expr.ops
		for Index = 1, #Ops do
			Item = Ops[Index]
			if Item then
				Callback(Item, Node, Peer)
			end
		end
	elseif Tag == "Closure" then
		local Caps = Expr.caps
		for Index = 1, #Caps do
			Item = Caps[Index].node
			if Item then
				Callback(Item, Node, Peer)
			end
		end
	end
end

local function ForEachStmtExpr(Str, Callback, Node, Peer)
	local Key = Str.k
	local Item
	if Key == "def" or Key == "mdef" or Key == "call" or Key == "eval" then
		Item = Str.e
		if Item then
			Callback(Item, Node, Peer)
		end
	elseif Key == "massign" then
		local Stores = Str.stores
		for Qi = 1, #Stores do
			local St = Stores[Qi]
			Item = St.o
			if Item then
				Callback(Item, Node, Peer)
			end
			Item = St.key
			if Item then
				Callback(Item, Node, Peer)
			end
		end
		local Vals = Str.vals
		for Qi = 1, #Vals do
			Item = Vals[Qi]
			if Item then
				Callback(Item, Node, Peer)
			end
		end
	elseif Key == "set" then
		Item = Str.o
		if Item then
			Callback(Item, Node, Peer)
		end
		Item = Str.key
		if Item then
			Callback(Item, Node, Peer)
		end
		Item = Str.v
		if Item then
			Callback(Item, Node, Peer)
		end
	elseif Key == "setg" or Key == "setu" then
		Item = Str.v
		if Item then
			Callback(Item, Node, Peer)
		end
	elseif Key == "setlist" then
		Item = Str.o
		if Item then
			Callback(Item, Node, Peer)
		end
		local Vals = Str.vals
		for Index = 1, #Vals do
			Item = Vals[Index]
			if Item then
				Callback(Item, Node, Peer)
			end
		end
	elseif Key == "ncdef" then
		Item = Str.o
		if Item then
			Callback(Item, Node, Peer)
		end
	elseif Key == "fgprep" then
		local Ops = Str.ops
		for Index = 1, #Ops do
			Item = Ops[Index]
			if Item then
				Callback(Item, Node, Peer)
			end
		end
	end
end

local function ForEachTermExpr(Tag, Callback, Node, Peer)
	local Key = Tag.k
	if Key == "if" then
		local Item = Tag.c
		if Item then
			Callback(Item, Node, Peer)
		end
	elseif Key == "ret" then
		local Vals = Tag.vals
		for Index = 1, #Vals do
			local Item = Vals[Index]
			if Item then
				Callback(Item, Node, Peer)
			end
		end
	end
end

local function ExprEffect(Expr)
	local Tag = Expr.t
	if Tag == "R" then
		local Ro = Cur.refOpen[Expr.r]
		return Ro ~= nil and (Expr.pc == nil or Ro[Expr.pc] == true), false
	end
	if Tag == "K" then
		return false, false
	end
	if Tag == "Call" or Tag == "MCall" then
		return true, true
	end
	if Tag == "G" or Tag == "U" then
		return true, false
	end
	local Rd = ReadsOnly[Tag] == true
	local C1, C2, C3, R2, W2
	if Tag == "Idx" then
		C1, C2 = Expr.o, Expr.k
	elseif Tag == "Bin" or Tag == "Cmp" or Tag == "And" or Tag == "Or" then
		C1, C2 = Expr.a, Expr.b
	elseif Tag == "Not" or Tag == "Neg" or Tag == "Len" then
		C1 = Expr.a
	elseif Tag == "IfElse" then
		C1, C2, C3 = Expr.c, Expr.a, Expr.b
	elseif Tag == "Concat" then
		local Local = Expr.l
		for Index = 1, #Local do
			local Item = Local[Index]
			if Item then
				R2, W2 = ExprEffect(Item)
				if W2 then
					return true, true
				end
				if R2 then
					Rd = true
				end
			end
		end
	elseif Tag == "Table" then
		local Items = Expr.items
		for Index = 1, #Items do
			local Key = Items[Index].k
			if Key and UnsafeKey(Key) then
				return true, true
			end
		end
		for Index = 1, #Items do
			local It = Items[Index]
			local Item = It.k
			if Item then
				R2, W2 = ExprEffect(Item)
				if W2 then
					return true, true
				end
				if R2 then
					Rd = true
				end
			end
			Item = It.v
			if Item then
				R2, W2 = ExprEffect(Item)
				if W2 then
					return true, true
				end
				if R2 then
					Rd = true
				end
			end
		end
	elseif Tag == "FNPrep" then
		local Ops = Expr.ops
		for Index = 1, #Ops do
			local Item = Ops[Index]
			if Item then
				R2, W2 = ExprEffect(Item)
				if W2 then
					return true, true
				end
				if R2 then
					Rd = true
				end
			end
		end
	elseif Tag == "Closure" then
		local Caps = Expr.caps
		for Index = 1, #Caps do
			local Item = Caps[Index].node
			if Item then
				R2, W2 = ExprEffect(Item)
				if W2 then
					return true, true
				end
				if R2 then
					Rd = true
				end
			end
		end
	end
	if C1 then
		R2, W2 = ExprEffect(C1)
		if W2 then
			return true, true
		end
		if R2 then
			Rd = true
		end
	end
	if C2 then
		R2, W2 = ExprEffect(C2)
		if W2 then
			return true, true
		end
		if R2 then
			Rd = true
		end
	end
	if C3 then
		R2, W2 = ExprEffect(C3)
		if W2 then
			return true, true
		end
		if R2 then
			Rd = true
		end
	end
	return Rd, false
end

local function CollectRegs(Expr, Out, Count)
	local Tag = Expr.t
	if Tag == "R" then
		Count = Count + 1
		Out[Count] = Expr.r
		return Count
	end
	if Tag == "K" or Tag == "G" or Tag == "U" then
		return Count
	end
	local Item
	if Tag == "Idx" then
		Item = Expr.o
		if Item then
			Count = CollectRegs(Item, Out, Count)
		end
		Item = Expr.k
		if Item then
			Count = CollectRegs(Item, Out, Count)
		end
	elseif Tag == "Call" then
		Item = Expr.f
		if Item then
			Count = CollectRegs(Item, Out, Count)
		end
		local First = Expr.a
		for Index = 1, #First do
			Item = First[Index]
			if Item then
				Count = CollectRegs(Item, Out, Count)
			end
		end
	elseif Tag == "MCall" then
		Item = Expr.o
		if Item then
			Count = CollectRegs(Item, Out, Count)
		end
		local First = Expr.a
		for Index = 1, #First do
			Item = First[Index]
			if Item then
				Count = CollectRegs(Item, Out, Count)
			end
		end
	elseif Tag == "Bin" or Tag == "Cmp" or Tag == "And" or Tag == "Or" then
		Item = Expr.a
		if Item then
			Count = CollectRegs(Item, Out, Count)
		end
		Item = Expr.b
		if Item then
			Count = CollectRegs(Item, Out, Count)
		end
	elseif Tag == "Not" or Tag == "Neg" or Tag == "Len" then
		Item = Expr.a
		if Item then
			Count = CollectRegs(Item, Out, Count)
		end
	elseif Tag == "Concat" then
		local Local = Expr.l
		for Index = 1, #Local do
			Item = Local[Index]
			if Item then
				Count = CollectRegs(Item, Out, Count)
			end
		end
	elseif Tag == "Table" then
		local Items = Expr.items
		for Index = 1, #Items do
			local It = Items[Index]
			Item = It.k
			if Item then
				Count = CollectRegs(Item, Out, Count)
			end
			Item = It.v
			if Item then
				Count = CollectRegs(Item, Out, Count)
			end
		end
	elseif Tag == "IfElse" then
		Item = Expr.c
		if Item then
			Count = CollectRegs(Item, Out, Count)
		end
		Item = Expr.a
		if Item then
			Count = CollectRegs(Item, Out, Count)
		end
		Item = Expr.b
		if Item then
			Count = CollectRegs(Item, Out, Count)
		end
	elseif Tag == "FNPrep" then
		local Ops = Expr.ops
		for Index = 1, #Ops do
			Item = Ops[Index]
			if Item then
				Count = CollectRegs(Item, Out, Count)
			end
		end
	elseif Tag == "Closure" then
		local Caps = Expr.caps
		for Index = 1, #Caps do
			Item = Caps[Index].node
			if Item then
				Count = CollectRegs(Item, Out, Count)
			end
		end
	end
	return Count
end

local function ExprReads(Expr, Reg)
	local Tag = Expr.t
	if Tag == "R" then
		return Expr.r == Reg
	end
	if Tag == "K" or Tag == "G" or Tag == "U" then
		return false
	end
	local Item
	if Tag == "Idx" then
		Item = Expr.o
		if Item and ExprReads(Item, Reg) then
			return true
		end
		Item = Expr.k
		if Item and ExprReads(Item, Reg) then
			return true
		end
	elseif Tag == "Call" then
		Item = Expr.f
		if Item and ExprReads(Item, Reg) then
			return true
		end
		local First = Expr.a
		for Index = 1, #First do
			Item = First[Index]
			if Item and ExprReads(Item, Reg) then
				return true
			end
		end
	elseif Tag == "MCall" then
		Item = Expr.o
		if Item and ExprReads(Item, Reg) then
			return true
		end
		local First = Expr.a
		for Index = 1, #First do
			Item = First[Index]
			if Item and ExprReads(Item, Reg) then
				return true
			end
		end
	elseif Tag == "Bin" or Tag == "Cmp" or Tag == "And" or Tag == "Or" then
		Item = Expr.a
		if Item and ExprReads(Item, Reg) then
			return true
		end
		Item = Expr.b
		if Item and ExprReads(Item, Reg) then
			return true
		end
	elseif Tag == "Not" or Tag == "Neg" or Tag == "Len" then
		Item = Expr.a
		if Item and ExprReads(Item, Reg) then
			return true
		end
	elseif Tag == "Concat" then
		local Local = Expr.l
		for Index = 1, #Local do
			Item = Local[Index]
			if Item and ExprReads(Item, Reg) then
				return true
			end
		end
	elseif Tag == "Table" then
		local Items = Expr.items
		for Index = 1, #Items do
			local It = Items[Index]
			Item = It.k
			if Item and ExprReads(Item, Reg) then
				return true
			end
			Item = It.v
			if Item and ExprReads(Item, Reg) then
				return true
			end
		end
	elseif Tag == "IfElse" then
		Item = Expr.c
		if Item and ExprReads(Item, Reg) then
			return true
		end
		Item = Expr.a
		if Item and ExprReads(Item, Reg) then
			return true
		end
		Item = Expr.b
		if Item and ExprReads(Item, Reg) then
			return true
		end
	elseif Tag == "FNPrep" then
		local Ops = Expr.ops
		for Index = 1, #Ops do
			Item = Ops[Index]
			if Item and ExprReads(Item, Reg) then
				return true
			end
		end
	elseif Tag == "Closure" then
		local Caps = Expr.caps
		for Index = 1, #Caps do
			Item = Caps[Index].node
			if Item and ExprReads(Item, Reg) then
				return true
			end
		end
	end
	return false
end

local EmptyRd = {}
local RdScratch = {}

local function PackRd(Scratch, Count)
	if Count == 0 then
		return EmptyRd
	end
	if Count == 1 then
		return { Scratch[1] }
	end
	if Count == 2 then
		return { Scratch[1], Scratch[2] }
	end
	if Count == 3 then
		return { Scratch[1], Scratch[2], Scratch[3] }
	end
	local Out = ctablecreate(Count)
	for Index = 1, Count do
		Out[Index] = Scratch[Index]
	end
	return Out
end

local function StmtReads(Str)
	local Key = Str.k
	local Scratch = RdScratch
	local Count = 0
	local Item
	if Key == "def" or Key == "mdef" or Key == "call" or Key == "eval" then
		Item = Str.e
		if Item then
			if Key == "def" and Item.t == "Closure" then
				local Caps, Dst = Item.caps, Str.dst
				for Ci = 1, #Caps do
					local Node = Caps[Ci].node
					if Node and Node.r ~= Dst then
						Count = CollectRegs(Node, Scratch, Count)
					end
				end
			else
				Count = CollectRegs(Item, Scratch, Count)
			end
		end
	elseif Key == "massign" then
		local Stores = Str.stores
		for Qi = 1, #Stores do
			local St = Stores[Qi]
			Item = St.o
			if Item then
				Count = CollectRegs(Item, Scratch, Count)
			end
			Item = St.key
			if Item then
				Count = CollectRegs(Item, Scratch, Count)
			end
		end
		local Vals = Str.vals
		for Qi = 1, #Vals do
			Item = Vals[Qi]
			if Item then
				Count = CollectRegs(Item, Scratch, Count)
			end
		end
	elseif Key == "set" then
		Item = Str.o
		if Item then
			Count = CollectRegs(Item, Scratch, Count)
		end
		Item = Str.key
		if Item then
			Count = CollectRegs(Item, Scratch, Count)
		end
		Item = Str.v
		if Item then
			Count = CollectRegs(Item, Scratch, Count)
		end
	elseif Key == "setg" or Key == "setu" then
		Item = Str.v
		if Item then
			Count = CollectRegs(Item, Scratch, Count)
		end
	elseif Key == "setlist" then
		Item = Str.o
		if Item then
			Count = CollectRegs(Item, Scratch, Count)
		end
		local Vals = Str.vals
		for Index = 1, #Vals do
			Item = Vals[Index]
			if Item then
				Count = CollectRegs(Item, Scratch, Count)
			end
		end
	elseif Key == "ncdef" then
		Item = Str.o
		if Item then
			Count = CollectRegs(Item, Scratch, Count)
		end
	elseif Key == "fgprep" then
		local Ops = Str.ops
		for Index = 1, #Ops do
			Item = Ops[Index]
			if Item then
				Count = CollectRegs(Item, Scratch, Count)
			end
		end
	end
	return PackRd(Scratch, Count)
end

local function StmtDefs(Str)
	local Key = Str.k
	if Key == "def" then
		return { Str.dst }
	elseif Key == "mdef" then
		return Str.dsts
	elseif Key == "ncdef" then
		return { Str.fnReg, Str.selfReg }
	end
	return nil
end

local function TermReads(Tag)
	local Key = Tag.k
	local Scratch = RdScratch
	local Count = 0
	if Key == "if" then
		local Item = Tag.c
		if Item then
			Count = CollectRegs(Item, Scratch, Count)
		end
	elseif Key == "ret" then
		local Vals = Tag.vals
		for Index = 1, #Vals do
			local Item = Vals[Index]
			if Item then
				Count = CollectRegs(Item, Scratch, Count)
			end
		end
	end
	if Key == "if" and Tag.c.t == "FNLoop" then
		Count = Count + 1
		Scratch[Count] = Tag.c.base + 2
	end
	return PackRd(Scratch, Count)
end

local function TermDefs(Tag)
	if Tag.k == "if" then
		local Item = Tag.c
		if Item.t == "FNPrep" or Item.t == "FNLoop" then
			return { Item.base + 2 }
		end
		if Item.t == "FGLoop" then
			local Data = {}
			for Index = 1, Item.nv do
				Data[Index] = Item.base + 2 + Index
			end
			return Data
		end
	end
	return nil
end

local function StmtEffect(Str)
	local Key = Str.k
	if
		Key == "call"
		or Key == "set"
		or Key == "setg"
		or Key == "setu"
		or Key == "setlist"
		or Key == "massign"
		or Key == "close"
		or Key == "fgprep"
	then
		return true, true
	end
	local Rd, Wr = false, false
	if Key == "def" or Key == "mdef" or Key == "eval" then
		local Item = Str.e
		if Item then
			Rd, Wr = ExprEffect(Item)
		end
	elseif Key == "ncdef" then
		local Item = Str.o
		if Item then
			Rd, Wr = ExprEffect(Item)
		end
		Rd = true
	end
	if Key == "def" then
		if IsRefLive(Str.dst, Str.pc) then
			Wr = true
		end
	elseif Key == "mdef" then
		local Ds = Str.dsts
		for Index = 1, #Ds do
			if IsRefLive(Ds[Index], Str.pc) then
				Wr = true
			end
		end
	elseif Key == "ncdef" then
		if IsRefLive(Str.fnReg, Str.pc) or IsRefLive(Str.selfReg, Str.pc) then
			Wr = true
		end
	end
	return Rd, Wr
end

return {
	Cur = Cur,
	EmptyRd = EmptyRd,
	ExprEffect = ExprEffect,
	ExprReads = ExprReads,
	FmtNumber = FmtNumber,
	FmtString = FmtString,
	ForEachChild2 = ForEachChild2,
	ForEachStmtExpr = ForEachStmtExpr,
	ForEachTermExpr = ForEachTermExpr,
	IdentCache = IdentCache,
	IsIdent = IsIdent,
	IsRefLive = IsRefLive,
	KNil = KNil,
	Kbool = Kbool,
	Keywords2 = Keywords2,
	Kn = Kn,
	Knum = Knum,
	Kstr = Kstr,
	KtBool = KtBool,
	KtInt = KtInt,
	KtNil = KtNil,
	KtNum = KtNum,
	KtStr = KtStr,
	KtVector = KtVector,
	KtVectord = KtVectord,
	Neg = Neg,
	OwnEffect = OwnEffect,
	StmtDefs = StmtDefs,
	StmtEffect = StmtEffect,
	StmtReads = StmtReads,
	TermDefs = TermDefs,
	TermReads = TermReads,
}
end)()

modules["Lifter"] = (function()
local BytecodeUpdater = modules["BytecodeUpdater"]
local Constants = modules["Constants"]
local Ir = modules["Ir"]
local OpIds = modules["OpIds"]

local BytecodeUpdateStatus = BytecodeUpdater.BytecodeUpdateStatus
local LbcConstantClassShape = Constants.LbcConstantClassShape
local EmptyRd = Ir.EmptyRd
local KNil = Ir.KNil
local Kbool = Ir.Kbool
local Kn = Ir.Kn
local Knum = Ir.Knum
local Kstr = Ir.Kstr
local KtBool = Ir.KtBool
local KtInt = Ir.KtInt
local KtNil = Ir.KtNil
local KtNum = Ir.KtNum
local KtStr = Ir.KtStr
local KtVector = Ir.KtVector
local KtVectord = Ir.KtVectord
local OpUnsup = OpIds.OpUnsup
local Opid = OpIds.Opid

local Binops = {
	ADD = "+",
	SUB = "-",
	MUL = "*",
	DIV = "/",
	MOD = "%",
	POW = "^",
	IDIV = "//",
	ADDK = "+",
	SUBK = "-",
	MULK = "*",
	DIVK = "/",
	MODK = "%",
	POWK = "^",
	IDIVK = "//",
}

local Nops = {
	NOP = true,
	BREAK = true,
	COVERAGE = true,
	PREPVARARGS = true,
	FASTCALL = true,
	FASTCALL1 = true,
	FASTCALL2 = true,
	FASTCALL2K = true,
	FASTCALL3 = true,
	FASTPCALL = true,
	CMPPROTO = true,
	NATIVECALL = true,
	CAPTURE = true,
}

local function ConstNode(Kv)
	local Ty, Value = Kv.Type, Kv.Value
	if Ty == KtNil then
		return KNil()
	elseif Ty == KtBool then
		return Kbool(Value and true or false)
	elseif Ty == KtNum then
		return Knum(Value)
	elseif Ty == KtStr then
		return Kstr(Value)
	elseif Ty == KtVector or Ty == KtVectord then
		return Kn("vec", Value)
	elseif Ty == KtInt then
		return Kn("int", Value)
	end
	return Kn("unsup", "constant type " .. ctostring(Ty))
end

local function TermSuccList(Tag)
	if Tag.k == "goto" then
		return { Tag.to }
	elseif Tag.k == "if" then
		return { Tag.t, Tag.f }
	end
	return {}
end

local BinopRhsConst = { ADDK = true, SUBK = true, MULK = true, DIVK = true, MODK = true, POWK = true, IDIVK = true }

local Jumplike = {
	JUMP = true,
	JUMPBACK = true,
	JUMPX = true,
	JUMPIF = true,
	JUMPIFNOT = true,
	JUMPIFEQ = true,
	JUMPIFLE = true,
	JUMPIFLT = true,
	JUMPIFNOTEQ = true,
	JUMPIFNOTLE = true,
	JUMPIFNOTLT = true,
	JUMPXEQKNIL = true,
	JUMPXEQKB = true,
	JUMPXEQKN = true,
	JUMPXEQKS = true,
	FORNPREP = true,
	FORNLOOP = true,
	FORGPREP = true,
	FORGPREP_NEXT = true,
	FORGPREP_INEXT = true,
	FORGLOOP = true,
}

local NoPendingTables = {}

local FastcallOps = {
	FASTCALL = true,
	FASTCALL1 = true,
	FASTCALL2 = true,
	FASTCALL2K = true,
	FASTCALL3 = true,
	FASTPCALL = true,
}

local Lift
local SOps, SPcs, SAuxs, SK, SProto, SData
local SBlockAt, STgts, SCapsOf
local SCur, SSt, SNs
local SPendingMv
local SFastNext = false
local SPendingTables = nil
local SRefSites, SRefSitesN = nil, 0
local SAnyClose = false

local function Rp(Reg, Pc)
	return { t = "R", r = Reg, pc = Pc, var = nil }
end

local function Kconst(Idx)
	local Kv = SK[Idx + 1]
	if not Kv then
		return Kn("unsup", "missing constant " .. ctostring(Idx))
	end
	return ConstNode(Kv)
end

local function Kstring(Idx)
	local Kv = SK[Idx + 1]
	return Kv and Kv.Value
end

local function Blk(Index)
	local Block = SBlockAt[Index]
	if not Block then
		error("jump into the middle of a block at instruction " .. ctostring(Index))
	end
	return Block
end

local function TakeMultiArgs(First, Base, Pc, Tail2)
	local Nr = Base - First
	if Nr < 0 then
		Nr = 0
	end
	local List = ctablecreate(Nr + 1)
	local Tail = 0
	for Reg = First, Base - 1 do
		Tail = Tail + 1
		List[Tail] = { t = "R", r = Reg, pc = Pc, var = nil }
	end
	List[Tail + 1] = Tail2
	return List
end

local function ImportExpr(Id)
	local Count = cbit32band(cbit32rshift(Id, 30), 3)
	local Expr
	for Key = 1, Count do
		local Idx = cbit32band(cbit32rshift(Id, 30 - 10 * Key), 1023)
		local Name = Kstring(Idx)
		if Key == 1 then
			Expr = { t = "G", name = Name }
		else
			Expr = { t = "Idx", o = Expr, k = Kstr(Name) }
		end
	end
	return Expr or Kn("unsup", "empty import")
end

local function NoteRefSite(Index)
	local Rs = SRefSites
	if not Rs then
		Rs = {}
		SRefSites = Rs
	end
	local Mark = SRefSitesN + 1
	SRefSitesN = Mark
	Rs[Mark] = { block = SCur, idx = SNs, caps = SCapsOf[Index] }
end

local CCapture, CClosure, CJump, CJumpx, CLoadb, CReturn = 1, 2, 3, 4, 5, 6
local Cls = ctablecreate(OpUnsup, 0)
Cls[Opid.CAPTURE] = CCapture
Cls[Opid.NEWCLOSURE] = CClosure
Cls[Opid.DUPCLOSURE] = CClosure

for Name in cpairs(Jumplike) do
	Cls[Opid[Name]] = CJump
end

Cls[Opid.JUMPX] = CJumpx
Cls[Opid.LOADB] = CLoadb
Cls[Opid.RETURN] = CReturn
local IdCapture = Opid.CAPTURE
local Handlers = ctablecreate(OpUnsup)

local function Reg(Name, Callback)
	local Id = Opid[Name]
	if Id == nil then
		error("lift: no opcode id for " .. Name)
	end
	Handlers[Id] = Callback
end

Reg("MOVE", function(Raw, RegA, Index, Pc)
	local RegB = (Raw // 65536) % 256
	return { t = "R", r = RegB, pc = Pc, var = nil }, { RegB }
end)

Reg("GETUPVAL", function(Raw, RegA, Index, Pc)
	return { t = "U", i = (Raw // 65536) % 256 }, EmptyRd
end)

Reg("LOADK", function(Raw, RegA, Index, Pc)
	local Expr = Kconst(Raw // 65536)
	if Expr.t == "K" then
		return Expr, EmptyRd
	end
	return Expr
end)

Reg("LOADN", function(Raw, RegA, Index, Pc)
	local Bx = Raw // 65536
	return { t = "K", kind = "num", v = (Bx >= 0x8000) and (Bx - 0x10000) or Bx }, EmptyRd
end)

Reg("LOADNIL", function(Raw, RegA, Index, Pc)
	return KNil(), EmptyRd
end)

Reg("LOADB", function(Raw, RegA, Index, Pc)
	local RegB, Compiler = (Raw // 65536) % 256, Raw // 16777216
	SNs = SNs + 1
	SSt[SNs] = { k = "def", dst = RegA, e = Kbool(RegB ~= 0), pc = Pc, _rd = EmptyRd, _ef = nil, did = nil, dvar = nil }
	if Compiler ~= 0 then
		SCur.term = { k = "goto", to = Blk(STgts[Index]), pc = Pc, _rd = nil }
	end
end)

Reg("LOADKX", function(Raw, RegA, Index, Pc)
	return Kconst(SAuxs[Index])
end)

Reg("GETIMPORT", function(Raw, RegA, Index, Pc)
	return ImportExpr(SAuxs[Index] or 0), EmptyRd
end)

Reg("GETGLOBAL", function(Raw, RegA, Index, Pc)
	return { t = "G", name = Kstring(SAuxs[Index]) }, EmptyRd
end)

Reg("SETGLOBAL", function(Raw, RegA, Index, Pc)
	SNs = SNs + 1
	SSt[SNs] = {
		k = "setg",
		name = Kstring(SAuxs[Index]),
		v = { t = "R", r = RegA, pc = Pc, var = nil },
		pc = Pc,
		_rd = { RegA },
		_ef = nil,
	}
end)

Reg("SETUPVAL", function(Raw, RegA, Index, Pc)
	SNs = SNs + 1
	SSt[SNs] = {
		k = "setu",
		i = (Raw // 65536) % 256,
		v = { t = "R", r = RegA, pc = Pc, var = nil },
		pc = Pc,
		_rd = { RegA },
		_ef = nil,
	}
end)

Reg("CLOSEUPVALS", function(Raw, RegA, Index, Pc)
	SAnyClose = true
	SNs = SNs + 1
	SSt[SNs] = { k = "close", a = RegA, pc = Pc, _rd = nil, _ef = nil }
end)

local function GetTableKS(Udata)
	return function(Raw, RegA, Index, Pc)
		local Ki = SAuxs[Index]
		if Udata then
			Ki = cbit32band(Ki, 0xFFFF)
		end
		local RegB = (Raw // 65536) % 256
		return {
			t = "Idx",
			o = { t = "R", r = RegB, pc = Pc, var = nil },
			k = { t = "K", kind = "str", v = Kstring(Ki) },
		}, { RegB }
	end
end

Reg("GETTABLEKS", GetTableKS(false))
Reg("GETUDATAKS", GetTableKS(true))

Reg("GETTABLE", function(Raw, RegA, Index, Pc)
	local RegB, Compiler = (Raw // 65536) % 256, Raw // 16777216
	return {
		t = "Idx",
		o = { t = "R", r = RegB, pc = Pc, var = nil },
		k = { t = "R", r = Compiler, pc = Pc, var = nil },
	}, { RegB, Compiler }
end)

Reg("GETTABLEN", function(Raw, RegA, Index, Pc)
	return {
		t = "Idx",
		o = { t = "R", r = (Raw // 65536) % 256, pc = Pc, var = nil },
		k = { t = "K", kind = "num", v = Raw // 16777216 + 1 },
	}
end)

local function SetTableKS(Udata)
	return function(Raw, RegA, Index, Pc)
		local Ki = SAuxs[Index]
		if Udata then
			Ki = cbit32band(Ki, 0xFFFF)
		end
		local RegB = (Raw // 65536) % 256
		SNs = SNs + 1
		SSt[SNs] = {
			k = "set",
			o = { t = "R", r = RegB, pc = Pc, var = nil },
			key = { t = "K", kind = "str", v = Kstring(Ki) },
			v = { t = "R", r = RegA, pc = Pc, var = nil },
			pc = Pc,
			_rd = { RegB, RegA },
			_ef = nil,
		}
	end
end

Reg("SETTABLEKS", SetTableKS(false))
Reg("SETUDATAKS", SetTableKS(true))

Reg("SETTABLE", function(Raw, RegA, Index, Pc)
	SNs = SNs + 1
	SSt[SNs] = {
		k = "set",
		o = { t = "R", r = (Raw // 65536) % 256, pc = Pc, var = nil },
		key = { t = "R", r = Raw // 16777216, pc = Pc, var = nil },
		v = { t = "R", r = RegA, pc = Pc, var = nil },
		pc = Pc,
		_rd = nil,
		_ef = nil,
	}
end)

Reg("SETTABLEN", function(Raw, RegA, Index, Pc)
	SNs = SNs + 1
	SSt[SNs] = {
		k = "set",
		o = { t = "R", r = (Raw // 65536) % 256, pc = Pc, var = nil },
		key = { t = "K", kind = "num", v = Raw // 16777216 + 1 },
		v = { t = "R", r = RegA, pc = Pc, var = nil },
		pc = Pc,
		_rd = nil,
		_ef = nil,
	}
end)

Reg("NEWTABLE", function(Raw, RegA, Index, Pc)
	return { t = "Table", items = {} }, EmptyRd
end)

local function TableFromTemplate(Kv)
	local Items
	local AnyPending = false
	local Tmpl = Kv and Kv.Value
	if Tmpl and Tmpl.Ids then
		local Tids = Tmpl.Ids
		local Nids = #Tids
		Items = ctablecreate(Nids)
		for Ii = 1, Nids do
			local Key = SK[Tids[Ii]]
			local Item = { k = Kstr(Key and Key.Value), v = nil, pending = true }
			local Ci = Tmpl.ConstantIndices and Tmpl.ConstantIndices[Ii]
			if Ci and Ci >= 0 then
				Item.v = Kconst(Ci)
				Item.pending = false
			else
				AnyPending = true
			end
			Items[Ii] = Item
		end
	else
		Items = {}
	end
	local Tbl = { t = "Table", items = Items, template = true }
	if AnyPending then
		if SPendingTables == nil then
			SPendingTables = {}
		end
		SPendingTables[#SPendingTables + 1] = Tbl
	end
	return Tbl
end

Reg("DUPTABLE", function(Raw, RegA, Index, Pc)
	return TableFromTemplate(SK[(Raw // 65536) + 1])
end)

Reg("SETLIST", function(Raw, RegA, Index, Pc)
	local RegB, Compiler = (Raw // 65536) % 256, Raw // 16777216
	local Vals
	if Compiler == 0 then
		if not SPendingMv then
			error("SETLIST with open values but no multi-value producer at pc " .. SPcs[Index])
		end
		Vals = TakeMultiArgs(RegB, SPendingMv.base, Pc, SPendingMv.expr)
		SPendingMv = nil
	else
		local Nv = Compiler - 1
		if Nv < 0 then
			Nv = 0
		end
		Vals = ctablecreate(Nv)
		local Tail = 0
		for R = RegB, RegB + Compiler - 2 do
			Tail = Tail + 1
			Vals[Tail] = { t = "R", r = R, pc = Pc, var = nil }
		end
	end
	SNs = SNs + 1
	SSt[SNs] = {
		k = "setlist",
		o = { t = "R", r = RegA, pc = Pc, var = nil },
		start = SAuxs[Index],
		vals = Vals,
		pc = Pc,
		_rd = nil,
		_ef = nil,
	}
end)

local function NameCall(Udata)
	return function(Raw, RegA, Index, Pc)
		local Ki = SAuxs[Index]
		if Udata then
			Ki = cbit32band(Ki, 0xFFFF)
		end
		local RegB = (Raw // 65536) % 256
		SNs = SNs + 1
		SSt[SNs] = {
			k = "ncdef",
			fnReg = RegA,
			selfReg = RegA + 1,
			o = { t = "R", r = RegB, pc = Pc, var = nil },
			name = Kstring(Ki),
			pc = Pc,
			_rd = { RegB },
			_ef = nil,
		}
	end
end

Reg("NAMECALL", NameCall(false))
Reg("NAMECALLUDATA", NameCall(true))

Reg("NEWCLASS", function(Raw, RegA, Index, Pc)
	local RegB, Compiler = (Raw // 65536) % 256, Raw // 16777216
	local Kv = SK[(SAuxs[Index] or 0) + 1]
	local Shape = Kv and Kv.Type == LbcConstantClassShape and Kv.Value or nil
	local NameK = Shape and SK[Shape.ClassName + 1]
	local Args = { Kstr(NameK and NameK.Value or "Class") }
	local Rd = EmptyRd
	local Open = (Compiler % 2) == 1
	if RegB ~= 0xFF then
		Args[2] = { t = "R", r = RegB, pc = Pc, var = nil }
		Rd = { RegB }
	end
	if Open then
		Args[2] = Args[2] or KNil()
		Args[3] = Kbool(true)
	end
	return { t = "Call", f = { t = "G", name = "class" }, a = Args, multi = false }, Rd
end)

Reg("NEWCLASSMEMBER", function(Raw, RegA, Index, Pc)
	local RegB, Compiler = (Raw // 65536) % 256, Raw // 16777216
	local Aux = SAuxs[Index] or 0
	local Name
	if RegB % 2 == 1 then
		Name = "_pmethod" .. cbit32band(Aux, 0xFF)
	else
		Name = Kstring(Aux) or ("member" .. Aux)
	end
	SNs = SNs + 1
	SSt[SNs] = {
		k = "set",
		o = { t = "R", r = RegA, pc = Pc, var = nil },
		key = Kstr(Name),
		v = { t = "R", r = Compiler, pc = Pc, var = nil },
		pc = Pc,
		_rd = { RegA, Compiler },
		_ef = nil,
	}
end)

Reg("CONSTRUCT", function(Raw, RegA, Index, Pc)
	local Fb = (SProto.RawProto or SProto).Feedback
	local Slot = Fb and Fb[(SAuxs[Index] or 0) + 1]
	local Kv = Slot and Slot.Pc and SK[Slot.Pc + 1] or nil
	return TableFromTemplate(Kv)
end)

Reg("FINCONSTRUCT", function() end)

Reg("GETPRIVATEFIELD", function(Raw, RegA, Index, Pc)
	local RegB = (Raw // 65536) % 256
	local Aux = SAuxs[Index] or 0
	local IsStatic = cbit32band(cbit32rshift(Aux, 8), 1) == 1
	local Name = (IsStatic and "_pmethod" or "_pfield") .. cbit32band(Aux, 0xFF)
	if cbit32band(cbit32rshift(Aux, 9), 1) == 1 then
		SNs = SNs + 1
		SSt[SNs] = {
			k = "ncdef",
			fnReg = RegA,
			selfReg = RegA + 1,
			o = { t = "R", r = RegB, pc = Pc, var = nil },
			name = Name,
			pc = Pc,
			_rd = { RegB },
			_ef = nil,
		}
		return
	end
	return { t = "Idx", o = { t = "R", r = RegB, pc = Pc, var = nil }, k = Kstr(Name) }, { RegB }
end)

Reg("SETPRIVATEFIELD", function(Raw, RegA, Index, Pc)
	local RegB = (Raw // 65536) % 256
	SNs = SNs + 1
	SSt[SNs] = {
		k = "set",
		o = { t = "R", r = RegB, pc = Pc, var = nil },
		key = Kstr("_pfield" .. cbit32band(SAuxs[Index] or 0, 0xFF)),
		v = { t = "R", r = RegA, pc = Pc, var = nil },
		pc = Pc,
		_rd = { RegB, RegA },
		_ef = nil,
	}
end)

local function CallHandler(Raw, RegA, Index, Pc)
	local RegB, Compiler = (Raw // 65536) % 256, Raw // 16777216
	local Args
	if RegB == 0 then
		if not SPendingMv then
			error("CALL with open arguments but no multi-value producer at pc " .. SPcs[Index])
		end
		Args = TakeMultiArgs(RegA + 1, SPendingMv.base, Pc, SPendingMv.expr)
		SPendingMv = nil
	elseif RegB == 1 then
		Args = {}
	else
		Args = ctablecreate(RegB - 1)
		local Tail = 0
		for Reg = RegA + 1, RegA + RegB - 1 do
			Tail = Tail + 1
			Args[Tail] = { t = "R", r = Reg, pc = Pc, var = nil }
		end
	end
	local Call
	if SFastNext then
		Call = {
			t = "Call",
			f = { t = "R", r = RegA, pc = Pc, var = nil },
			a = Args,
			multi = (Compiler == 0),
			fast = true,
		}
		SFastNext = false
	else
		Call = { t = "Call", f = { t = "R", r = RegA, pc = Pc, var = nil }, a = Args, multi = (Compiler == 0) }
	end
	local Crd = nil
	if RegB >= 1 then
		if RegB == 1 then
			Crd = { RegA }
		elseif RegB == 2 then
			Crd = { RegA, RegA + 1 }
		elseif RegB == 3 then
			Crd = { RegA, RegA + 1, RegA + 2 }
		else
			Crd = ctablecreate(RegB)
			for Tail = 1, RegB do
				Crd[Tail] = RegA + Tail - 1
			end
		end
	end
	if Compiler == 0 then
		SPendingMv = { base = RegA, expr = Call }
	elseif Compiler == 1 then
		SNs = SNs + 1
		SSt[SNs] = { k = "call", e = Call, pc = Pc, _rd = Crd, _ef = nil }
	elseif Compiler == 2 then
		return Call, Crd
	else
		local Dsts = ctablecreate(Compiler - 1)
		local Tail = 0
		for Reg = RegA, RegA + Compiler - 2 do
			Tail = Tail + 1
			Dsts[Tail] = Reg
		end
		SNs = SNs + 1
		SSt[SNs] = { k = "mdef", dsts = Dsts, e = Call, pc = Pc, _rd = Crd, _ef = nil, dids = nil, dvars = nil }
	end
	return nil
end

Reg("CALL", CallHandler)
Reg("CALLFB", CallHandler)

Reg("RETURN", function(Raw, RegA, Index, Pc)
	local RegB = (Raw // 65536) % 256
	local Vals
	if RegB == 0 then
		if not SPendingMv then
			error("RETURN with open values but no multi-value producer at pc " .. SPcs[Index])
		end
		Vals = TakeMultiArgs(RegA, SPendingMv.base, Pc, SPendingMv.expr)
		SPendingMv = nil
	elseif RegB == 1 then
		Vals = {}
	else
		Vals = ctablecreate(RegB - 1)
		local Tail = 0
		for R = RegA, RegA + RegB - 2 do
			Tail = Tail + 1
			Vals[Tail] = { t = "R", r = R, pc = Pc, var = nil }
		end
	end
	SCur.term = { k = "ret", vals = Vals, pc = Pc, _rd = nil }
end)

local function HFast()
	SFastNext = true
end

for Name in cpairs(FastcallOps) do
	Reg(Name, HFast)
end

Reg("NEWCLOSURE", function(Raw, RegA, Index, Pc)
	local Child = SProto.Protos[(Raw // 65536) + 1]
	SNs = SNs + 1
	SSt[SNs] = {
		k = "def",
		dst = RegA,
		e = { t = "Closure", proto = Child, caps = SCapsOf[Index] or {} },
		pc = Pc,
		_rd = nil,
		_ef = nil,
		did = nil,
		dvar = nil,
	}
	NoteRefSite(Index)
end)

Reg("DUPCLOSURE", function(Raw, RegA, Index, Pc)
	local Kv = SK[(Raw // 65536) + 1]
	local Child = Kv and SData.Protos[(Kv.Value or 0) + 1]
	SNs = SNs + 1
	SSt[SNs] = {
		k = "def",
		dst = RegA,
		e = { t = "Closure", proto = Child, caps = SCapsOf[Index] or {} },
		pc = Pc,
		_rd = nil,
		_ef = nil,
		did = nil,
		dvar = nil,
	}
	NoteRefSite(Index)
end)

local function JumpXEQK(Kind)
	return function(Raw, RegA, Index, Pc)
		local Aux = SAuxs[Index] or 0
		local NotFlag = cbit32band(cbit32rshift(Aux, 31), 1)
		local Rhs
		if Kind == "NIL" then
			Rhs = KNil()
		elseif Kind == "B" then
			Rhs = Kbool(cbit32band(Aux, 1) == 1)
		else
			Rhs = Kconst(cbit32band(Aux, 0xFFFFFF))
		end
		local Item = {
			t = "Cmp",
			op = (NotFlag == 1) and "==" or "~=",
			a = { t = "R", r = RegA, pc = Pc, var = nil },
			b = Rhs,
		}
		SCur.term = { k = "if", c = Item, t = Blk(Index + 1), f = Blk(STgts[Index]), pc = Pc, _rd = nil }
	end
end

Reg("JUMPXEQKS", JumpXEQK("S"))
Reg("JUMPXEQKN", JumpXEQK("N"))
Reg("JUMPXEQKB", JumpXEQK("B"))
Reg("JUMPXEQKNIL", JumpXEQK("NIL"))

Reg("JUMPIFNOT", function(Raw, RegA, Index, Pc)
	SCur.term = {
		k = "if",
		c = { t = "R", r = RegA, pc = Pc, var = nil },
		t = Blk(Index + 1),
		f = Blk(STgts[Index]),
		pc = Pc,
		_rd = nil,
	}
end)

Reg("JUMPIF", function(Raw, RegA, Index, Pc)
	SCur.term = {
		k = "if",
		c = { t = "Not", a = { t = "R", r = RegA, pc = Pc, var = nil } },
		t = Blk(Index + 1),
		f = Blk(STgts[Index]),
		pc = Pc,
		_rd = nil,
	}
end)

local function HGoto(Raw, RegA, Index, Pc)
	SCur.term = { k = "goto", to = Blk(STgts[Index]), pc = Pc, _rd = nil }
end

Reg("JUMP", HGoto)
Reg("JUMPBACK", HGoto)
Reg("JUMPX", HGoto)

local function CmpJump(Sym, Wrap)
	return function(Raw, RegA, Index, Pc)
		local Item
		local Aux = SAuxs[Index]
		local Ra, Rb = { t = "R", r = RegA, pc = Pc, var = nil }, { t = "R", r = Aux, pc = Pc, var = nil }
		if Wrap then
			Item = { t = "Not", a = { t = "Cmp", op = Sym, a = Ra, b = Rb } }
		else
			Item = { t = "Cmp", op = Sym, a = Ra, b = Rb }
		end
		SCur.term = { k = "if", c = Item, t = Blk(Index + 1), f = Blk(STgts[Index]), pc = Pc, _rd = nil }
	end
end

Reg("JUMPIFEQ", CmpJump("~=", false))
Reg("JUMPIFNOTEQ", CmpJump("==", false))
Reg("JUMPIFLE", CmpJump("<=", true))
Reg("JUMPIFNOTLE", CmpJump("<=", false))
Reg("JUMPIFLT", CmpJump("<", true))
Reg("JUMPIFNOTLT", CmpJump("<", false))

Reg("FORNPREP", function(Raw, RegA, Index, Pc)
	SCur.term = {
		k = "if",
		c = { t = "FNPrep", base = RegA, ops = { Rp(RegA, Pc), Rp(RegA + 1, Pc), Rp(RegA + 2, Pc) } },
		t = Blk(Index + 1),
		f = Blk(STgts[Index]),
		pc = Pc,
		_rd = nil,
	}
end)

Reg("FORNLOOP", function(Raw, RegA, Index, Pc)
	SCur.term =
		{ k = "if", c = { t = "FNLoop", base = RegA }, t = Blk(STgts[Index]), f = Blk(Index + 1), pc = Pc, _rd = nil }
end)

local function HForgPrep(Raw, RegA, Index, Pc)
	SNs = SNs + 1
	SSt[SNs] = {
		k = "fgprep",
		base = RegA,
		ops = { Rp(RegA, Pc), Rp(RegA + 1, Pc), Rp(RegA + 2, Pc) },
		pc = Pc,
		_rd = nil,
		_ef = nil,
	}
	SCur.term = { k = "goto", to = Blk(STgts[Index]), pc = Pc, _rd = nil }
end

Reg("FORGPREP", HForgPrep)
Reg("FORGPREP_NEXT", HForgPrep)
Reg("FORGPREP_INEXT", HForgPrep)

Reg("FORGLOOP", function(Raw, RegA, Index, Pc)
	local Aux = SAuxs[Index] or 0
	SCur.term = {
		k = "if",
		c = {
			t = "FGLoop",
			base = RegA,
			nv = cbit32band(Aux, 0xFF),
			ipairs = cbit32band(cbit32rshift(Aux, 31), 1) == 1,
		},
		t = Blk(STgts[Index]),
		f = Blk(Index + 1),
		pc = Pc,
		_rd = nil,
	}
end)

local function Binop(Sym, RhsConst)
	return function(Raw, RegA, Index, Pc)
		local Rhs, Rdc
		local RegB, Compiler = (Raw // 65536) % 256, Raw // 16777216
		if RhsConst then
			Rhs = Kconst(Compiler)
			if Rhs.t == "K" then
				Rdc = { RegB }
			end
		else
			Rhs = { t = "R", r = Compiler, pc = Pc, var = nil }
			Rdc = { RegB, Compiler }
		end
		return { t = "Bin", op = Sym, a = { t = "R", r = RegB, pc = Pc, var = nil }, b = Rhs }, Rdc
	end
end

for Name, Sym in cpairs(Binops) do
	Reg(Name, Binop(Sym, BinopRhsConst[Name] == true))
end

Reg("SUBRK", function(Raw, RegA, Index, Pc)
	return {
		t = "Bin",
		op = "-",
		a = Kconst((Raw // 65536) % 256),
		b = { t = "R", r = Raw // 16777216, pc = Pc, var = nil },
	}
end)

Reg("DIVRK", function(Raw, RegA, Index, Pc)
	return {
		t = "Bin",
		op = "/",
		a = Kconst((Raw // 65536) % 256),
		b = { t = "R", r = Raw // 16777216, pc = Pc, var = nil },
	}
end)

Reg("AND", function(Raw, RegA, Index, Pc)
	return {
		t = "And",
		a = { t = "R", r = (Raw // 65536) % 256, pc = Pc, var = nil },
		b = { t = "R", r = Raw // 16777216, pc = Pc, var = nil },
	}
end)

Reg("OR", function(Raw, RegA, Index, Pc)
	return {
		t = "Or",
		a = { t = "R", r = (Raw // 65536) % 256, pc = Pc, var = nil },
		b = { t = "R", r = Raw // 16777216, pc = Pc, var = nil },
	}
end)

Reg("ANDK", function(Raw, RegA, Index, Pc)
	return { t = "And", a = { t = "R", r = (Raw // 65536) % 256, pc = Pc, var = nil }, b = Kconst(Raw // 16777216) }
end)

Reg("ORK", function(Raw, RegA, Index, Pc)
	return { t = "Or", a = { t = "R", r = (Raw // 65536) % 256, pc = Pc, var = nil }, b = Kconst(Raw // 16777216) }
end)

Reg("CONCAT", function(Raw, RegA, Index, Pc)
	local Lo, Hi = (Raw // 65536) % 256, Raw // 16777216
	local Nl = Hi - Lo + 1
	if Nl < 0 then
		Nl = 0
	end
	local Local = ctablecreate(Nl)
	local Tail = 0
	for R = Lo, Hi do
		Tail = Tail + 1
		Local[Tail] = { t = "R", r = R, pc = Pc, var = nil }
	end
	return { t = "Concat", l = Local }
end)

local function Unary(Tag)
	return function(Raw, RegA, Index, Pc)
		local RegB = (Raw // 65536) % 256
		return { t = Tag, a = { t = "R", r = RegB, pc = Pc, var = nil } }, { RegB }
	end
end

Reg("NOT", Unary("Not"))
Reg("MINUS", Unary("Neg"))
Reg("LENGTH", Unary("Len"))

Reg("GETVARARGS", function(Raw, RegA, Index, Pc)
	local RegB = (Raw // 65536) % 256
	if RegB == 0 then
		SPendingMv = { base = RegA, expr = { t = "Vararg", multi = true } }
	elseif RegB == 2 then
		return { t = "Vararg", multi = false }
	elseif RegB > 2 then
		local Dsts = ctablecreate(RegB - 2 + 1)
		local Tail = 0
		for R = RegA, RegA + RegB - 2 do
			Tail = Tail + 1
			Dsts[Tail] = R
		end
		SNs = SNs + 1
		SSt[SNs] = {
			k = "mdef",
			dsts = Dsts,
			e = { t = "Vararg", multi = false },
			pc = Pc,
			_rd = nil,
			_ef = nil,
			dids = nil,
			dvars = nil,
		}
	end
	return nil
end)

local function HNop() end

for Name in cpairs(Nops) do
	local Id = Opid[Name]
	if Id == nil then
		error("lift: no opcode id for " .. Name)
	end
	if Handlers[Id] == nil then
		Handlers[Id] = HNop
	end
end

Handlers[OpUnsup] = function(Raw, RegA, Index, Pc)
	local Doc = BytecodeUpdateStatus.Docs[SOps[Index]]
	local Why = Doc and Doc.Desc and Doc.Desc ~= "" and (" -- " .. Doc.Desc:gsub('[%]"\\]', "'"):sub(1, 100)) or ""
	return { t = "Unsup", text = "unsupported opcode " .. ctostring(SOps[Index]) .. Why }
end

for Id = 1, OpUnsup do
	if Handlers[Id] == nil then
		error("lift: opcode id " .. Id .. " has no handler")
	end
end

function Lift(Proto, Data)
	local Ops, Pcs, Words, Auxs = Proto.OpNames, Proto.OpPcs, Proto.OpWords, Proto.OpAux
	local Count = Proto.OpCount
	local Constant = Proto.Constants
	local Ids = Proto.OpIds
	if not Ids then
		Ids = ctablecreate(Count)
		for Index = 1, Count do
			Ids[Index] = Opid[Ops[Index]] or OpUnsup
		end
	end
	SOps, SPcs, SAuxs, SK, SProto, SData = Ops, Pcs, Auxs, Constant, Proto, Data
	SCapsOf, SPendingMv, SFastNext, SPendingTables, SRefSites, SRefSitesN, SAnyClose =
		nil, nil, false, nil, nil, 0, false
	SCur, SSt, SNs = nil, nil, 0

	local PcToIdx = ctablecreate(Count > 0 and (Pcs[Count] + 2) or 0)
	local Skip = nil
	local RefRegs = {}
	local CapsOf = nil
	local CurCaps, CurN, ClosurePc = nil, 0, nil
	for Index = 1, Count do
		PcToIdx[Pcs[Index]] = Index
		local Item = Cls[Ids[Index]]
		if Item == CCapture and CurCaps then
			if not Skip then
				Skip = {}
			end
			Skip[Index] = true
			local Word = Words[Index]
			local CA, CB = (Word // 256) % 256, (Word // 65536) % 256
			CurN = CurN + 1
			if CA == 2 then
				CurCaps[CurN] = { mode = "up", idx = CB }
			else
				local Node = { t = "R", r = CB, pc = ClosurePc, var = nil, noinline = true }
				if CA == 1 then
					RefRegs[CB] = true
					Node.refcap = true
				end
				CurCaps[CurN] = { mode = (CA == 1) and "ref" or "val", reg = CB, node = Node }
			end
		elseif Item == CClosure then
			CurCaps = {}
			CurN = 0
			ClosurePc = Pcs[Index]
			if not CapsOf then
				CapsOf = {}
			end
			CapsOf[Index] = CurCaps
		else
			CurCaps = nil
		end
	end
	SCapsOf = CapsOf

	local IsLeader = ctablecreate(Count + 1, false)
	IsLeader[1] = true
	local Tgts = ctablecreate(Count)
	for Index = 1, Count do
		local Item = Cls[Ids[Index]]
		if Item >= CJump then
			if Item == CReturn then
				if Index + 1 <= Count then
					IsLeader[Index + 1] = true
				end
			else
				local Raw = Words[Index]
				if Item ~= CLoadb or Raw // 16777216 ~= 0 then
					local Off
					if Item == CJumpx then
						local Sax = Raw // 256
						Off = (Sax >= 0x800000) and (Sax - 0x1000000) or Sax
					elseif Item == CLoadb then
						Off = Raw // 16777216
					else
						local Bx = Raw // 65536
						Off = (Bx >= 0x8000) and (Bx - 0x10000) or Bx
					end
					local Pc = Pcs[Index]
					local Tg = PcToIdx[Pc + 1 + Off]
					if not Tg then
						error("bad jump target at pc " .. ctostring(Pc))
					end
					Tgts[Index] = Tg
					if Tg >= 1 and Tg <= Count then
						IsLeader[Tg] = true
					end
					if Index + 1 <= Count then
						IsLeader[Index + 1] = true
					end
				end
			end
		end
	end
	STgts = Tgts

	local Blocks, BlockAt = {}, ctablecreate(Count + 1)
	local NBlocks = 0
	local Prev = nil
	local Moved = false
	for Index = 1, Count do
		local Lead = IsLeader[Index] or Moved
		if Skip and Ids[Index] == IdCapture and Skip[Index] then
			Moved = Lead
		else
			Moved = false
			if Lead then
				NBlocks = NBlocks + 1
				if Prev then
					Prev.stmts = ctablecreate(Index - Prev.first)
				end
				local Block = {
					id = NBlocks,
					stmts = nil,
					term = nil,
					preds = nil,
					succs = nil,
					first = Index,
					reach = nil,
					dead = nil,
					_clean = nil,
					lid = nil,
					webIdx = nil,
					loArr = nil,
					loOff = nil,
					liArr = nil,
					liOff = nil,
					liW = nil,
				}
				Blocks[NBlocks] = Block
				BlockAt[Index] = Block
				Prev = Block
			end
		end
	end
	if Prev then
		Prev.stmts = ctablecreate(Count + 1 - Prev.first)
	end
	SBlockAt = BlockAt

	local LastPc
	for Index = 1, Count do
		local Id = Ids[Index]
		if not (Id == IdCapture and Skip and Skip[Index]) then
			local Pc = Pcs[Index]
			local Block = BlockAt[Index]
			if Block then
				local Pb = SCur
				if Pb and not Pb.term then
					Pb.term = { k = "goto", to = Block, _rd = nil }
				end
				SCur = Block
				SSt = Block.stmts
				SNs = 0
				SPendingMv = nil
				SFastNext = false
			end
			local Raw = Words[Index]
			local RegA = (Raw // 256) % 256
			local Expr, Rdc = Handlers[Id](Raw, RegA, Index, Pc)
			if Expr then
				local Ns = SNs + 1
				SNs = Ns
				SSt[Ns] = { k = "def", dst = RegA, e = Expr, pc = Pc, _rd = Rdc, _ef = nil, did = nil, dvar = nil }
			end
			LastPc = Pc
		end
	end
	local Last = SCur
	if Last and not Last.term then
		Last.term = { k = "ret", vals = {}, pc = LastPc, _rd = nil }
	end

	for Bi = 1, NBlocks do
		local Block = Blocks[Bi]
		if not Block.term then
			Block.term = { k = "ret", vals = {} }
		end
	end

	local RefSites, AnyClose, PendingTables = SRefSites, SAnyClose, SPendingTables
	SOps, SPcs, SAuxs, SK, SProto, SData = nil, nil, nil, nil, nil, nil
	SBlockAt, STgts, SCapsOf, SCur, SSt, SPendingMv, SPendingTables, SRefSites = nil, nil, nil, nil, nil, nil, nil, nil

	local RefOpen = {}
	if next(RefRegs) ~= nil then
		if not RefSites then
			RefSites = {}
		end
		local FirstPc = ctablecreate(NBlocks)
		for Bi = 1, NBlocks do
			FirstPc[Bi] = Pcs[Blocks[Bi].first]
		end
		local CloseAt = nil
		if AnyClose then
			CloseAt = {}
			for Bi = 1, NBlocks do
				local Stmts = Blocks[Bi].stmts
				local List
				for Idx = 1, #Stmts do
					if Stmts[Idx].k == "close" then
						if not List then
							List = {}
						end
						List[#List + 1] = Idx
					end
				end
				CloseAt[Bi] = List
			end
		end
		local Regs = {}
		for _, Site in cipairs(RefSites) do
			for _, Cap in cipairs(Site.caps or {}) do
				if Cap.mode == "ref" then
					local Reg = Cap.reg
					local R = Regs[Reg]
					if not R then
						R = { iv = ctablecreate(NBlocks), done = ctablecreate(NBlocks, false) }
						Regs[Reg] = R
					end
					local IvR, Done = R.iv, R.done
					local function Mark(Block, From)
						local Stmts = Block.stmts
						local Bi = Block.id
						local StopIdx
						if CloseAt then
							local Cl = CloseAt[Bi]
							if Cl then
								for Tail = 1, #Cl do
									local Ci = Cl[Tail]
									if Ci >= From and Stmts[Ci].a <= Reg then
										StopIdx = Ci
										break
									end
								end
							end
						end
						local Lo, Hi
						if StopIdx then
							if From < StopIdx then
								Lo = Stmts[From].pc
								Hi = Stmts[StopIdx - 1].pc
							end
						else
							local Term = Block.term
							local Str = Stmts[From]
							if Str then
								Lo = Str.pc
							else
								Lo = Term.pc
							end
							Hi = Term.pc
							if not Hi then
								local Last = Stmts[#Stmts]
								Hi = Last and Last.pc
							end
						end
						if Lo and Hi then
							local List = IvR[Bi]
							if not List then
								IvR[Bi] = { Lo, Hi }
							else
								local Covered = false
								for Tail = 1, #List, 2 do
									if List[Tail] <= Lo and Hi <= List[Tail + 1] then
										Covered = true
										break
									end
								end
								if not Covered then
									List[#List + 1] = Lo
									List[#List + 1] = Hi
								end
							end
						end
						return StopIdx == nil
					end
					local Sb = Site.block
					local Stack, Sp = {}, 0
					local Visited = {}
					if Mark(Sb, Site.idx) then
						local Ss = TermSuccList(Sb.term)
						for Tail = 1, #Ss do
							local Str = Ss[Tail]
							if not Visited[Str] then
								Visited[Str] = true
								Sp = Sp + 1
								Stack[Sp] = Str
							end
						end
					end
					while Sp > 0 do
						local Block = Stack[Sp]
						Stack[Sp] = nil
						Sp = Sp - 1
						local Bi = Block.id
						if not Done[Bi] then
							Done[Bi] = true
							if Mark(Block, 1) then
								local Ss = TermSuccList(Block.term)
								for Tail = 1, #Ss do
									local Str = Ss[Tail]
									if not Visited[Str] then
										Visited[Str] = true
										Sp = Sp + 1
										Stack[Sp] = Str
									end
								end
							end
						end
					end
				end
			end
		end
		for Reg, R in cpairs(Regs) do
			local IvR = R.iv
			RefOpen[Reg] = setmetatable({}, {
				__index = function(_, Pc)
					local First, Z = 1, NBlocks
					while First < Z do
						local Mid = (First + Z + 1) // 2
						if FirstPc[Mid] <= Pc then
							First = Mid
						else
							Z = Mid - 1
						end
					end
					local List = IvR[First]
					if List then
						for Tail = 1, #List, 2 do
							if Pc >= List[Tail] and Pc <= List[Tail + 1] then
								return true
							end
						end
					end
					return nil
				end,
			})
		end
	end

	return {
		blocks = Blocks,
		entry = Blocks[1],
		refRegs = RefRegs,
		refOpen = RefOpen,
		maxStack = Proto.MaxStackSize,
		pendingTables = PendingTables or NoPendingTables,
	}
end

return {
	Lift = Lift,
	TermSuccList = TermSuccList,
}
end)()

modules["Liveness"] = (function()
local Ir = modules["Ir"]
local Lifter = modules["Lifter"]

local StmtDefs = Ir.StmtDefs
local StmtReads = Ir.StmtReads
local TermDefs = Ir.TermDefs
local TermReads = Ir.TermReads
local TermSuccList = Lifter.TermSuccList

local function IsMarker(Item)
	local Tag = Item.t
	return Tag == "FNPrep" or Tag == "FNLoop" or Tag == "FGLoop"
end

local function LiveBlocks(Cfg)
	local Cached = Cfg._live
	if Cached then
		return Cached
	end
	local Blocks = Cfg.blocks
	local Count = #Blocks
	local Out = ctablecreate(Count)
	local Mark = 0
	for Index = 1, Count do
		local Block = Blocks[Index]
		if not Block.dead then
			Mark = Mark + 1
			Out[Mark] = Block
		end
	end
	return Out
end

local function RebuildEdges(Cfg)
	Cfg._live = nil
	local Blocks = Cfg.blocks
	for Index = 1, #Blocks do
		local Block = Blocks[Index]
		Block.preds = {}
		Block.succs = nil
		Block.reach = false
	end
	local Stack = { Cfg.entry }
	Cfg.entry.reach = true
	local Sp = 1
	while Sp > 0 do
		local Block = Stack[Sp]
		Stack[Sp] = nil
		Sp = Sp - 1
		local Ss = TermSuccList(Block.term)
		Block.succs = Ss
		for Index = 1, #Ss do
			local Str = Ss[Index]
			if not Str.reach then
				Str.reach = true
				Sp = Sp + 1
				Stack[Sp] = Str
			end
		end
	end
	local NextByte = #Blocks
	local Out = ctablecreate(NextByte)
	local Mark = 0
	for Index = 1, NextByte do
		local Block = Blocks[Index]
		if not Block.reach then
			Block.dead = true
			Block.succs = {}
		end
	end
	for Index = 1, NextByte do
		local Block = Blocks[Index]
		if not Block.dead then
			Mark = Mark + 1
			Out[Mark] = Block
			local Ss = Block.succs
			for Tail = 1, #Ss do
				local Pos = Ss[Tail].preds
				Pos[#Pos + 1] = Block
			end
		end
	end
	Cfg._live = Out
end

local function ReadsOf(Str)
	local Item = Str._rd
	if not Item then
		Item = StmtReads(Str)
		Str._rd = Item
	end
	return Item
end

local function TermReadsCached(Tag)
	local Item = Tag._rd
	if not Item then
		Item = TermReads(Tag)
		Tag._rd = Item
	end
	return Item
end

local function LiveOutHas(Block, Reg)
	local Arr = Block.loArr
	if not Arr then
		local Lo = Block.liveOut
		return Lo ~= nil and Lo[Reg] == true
	end
	local Word = cbit32rshift(Reg, 5)
	if Reg < 0 or Word >= Block.liW then
		return false
	end
	return cbit32band(Arr[Block.loOff + Word + 1], cbit32lshift(1, cbit32band(Reg, 31))) ~= 0
end

local function LiveInHas(Block, Reg)
	local Arr = Block.liArr
	if not Arr then
		local Li = Block.liveIn
		return Li ~= nil and Li[Reg] == true
	end
	local Word = cbit32rshift(Reg, 5)
	if Reg < 0 or Word >= Block.liW then
		return false
	end
	return cbit32band(Arr[Block.liOff + Word + 1], cbit32lshift(1, cbit32band(Reg, 31))) ~= 0
end

local ComputeLiveness
local Bits = {}

for Key = 0, 31 do
	Bits[Key] = cbit32lshift(1, Key)
end

local function LiveUseDef(Blocks, NextByte, Exit)
	local Limit = Exit * 32
	local Size = NextByte * Exit
	local Use, Def = ctablecreate(Size, 0), ctablecreate(Size, 0)
	for Bi = 1, NextByte do
		local Block = Blocks[Bi]
		local Base = (Bi - 1) * Exit
		Block.lid = Bi
		local Stmts = Block.stmts
		for Si = 1, #Stmts do
			local Str = Stmts[Si]
			local Rd = ReadsOf(Str)
			for Tail = 1, #Rd do
				local Reg = Rd[Tail]
				if Reg < 0 or Reg >= Limit then
					return nil, Reg
				end
				local Word = Base + Reg // 32 + 1
				local Bit = Bits[Reg % 32]
				if cbit32band(Def[Word], Bit) == 0 then
					Use[Word] = cbit32bor(Use[Word], Bit)
				end
			end
			local Key = Str.k
			if Key == "def" then
				local Reg = Str.dst
				if Reg < 0 or Reg >= Limit then
					return nil, Reg
				end
				local Word = Base + Reg // 32 + 1
				Def[Word] = cbit32bor(Def[Word], Bits[Reg % 32])
			elseif Key == "mdef" then
				local Ds = Str.dsts
				for Tail = 1, #Ds do
					local Reg = Ds[Tail]
					if Reg < 0 or Reg >= Limit then
						return nil, Reg
					end
					local Word = Base + Reg // 32 + 1
					Def[Word] = cbit32bor(Def[Word], Bits[Reg % 32])
				end
			elseif Key == "ncdef" then
				local Reg = Str.fnReg
				if Reg ~= nil then
					if Reg < 0 or Reg >= Limit then
						return nil, Reg
					end
					local Word = Base + Reg // 32 + 1
					Def[Word] = cbit32bor(Def[Word], Bits[Reg % 32])
					Reg = Str.selfReg
					if Reg ~= nil then
						if Reg < 0 or Reg >= Limit then
							return nil, Reg
						end
						Word = Base + Reg // 32 + 1
						Def[Word] = cbit32bor(Def[Word], Bits[Reg % 32])
					end
				end
			end
		end
		local Term = Block.term
		local Rd = TermReadsCached(Term)
		for Tail = 1, #Rd do
			local Reg = Rd[Tail]
			if Reg < 0 or Reg >= Limit then
				return nil, Reg
			end
			local Word = Base + Reg // 32 + 1
			local Bit = Bits[Reg % 32]
			if cbit32band(Def[Word], Bit) == 0 then
				Use[Word] = cbit32bor(Use[Word], Bit)
			end
		end
		local Ds = TermDefs(Term)
		if Ds then
			for Tail = 1, #Ds do
				local Reg = Ds[Tail]
				if Reg < 0 or Reg >= Limit then
					return nil, Reg
				end
				local Word = Base + Reg // 32 + 1
				Def[Word] = cbit32bor(Def[Word], Bits[Reg % 32])
			end
		end
	end
	return Use, Def
end

local function ComputeLivenessSparse(Cfg, Blocks)
	Cfg.liveHash = true
	for _, Block in cipairs(Blocks) do
		local Use, Def = {}, {}
		for _, Str in cipairs(Block.stmts) do
			local Rd = ReadsOf(Str)
			for Tail = 1, #Rd do
				local Reg = Rd[Tail]
				if not Def[Reg] then
					Use[Reg] = true
				end
			end
			local Ds = StmtDefs(Str)
			if Ds then
				for _, Reg in cipairs(Ds) do
					Def[Reg] = true
				end
			end
		end
		local Rd = TermReadsCached(Block.term)
		for Tail = 1, #Rd do
			local Reg = Rd[Tail]
			if not Def[Reg] then
				Use[Reg] = true
			end
		end
		local Ds = TermDefs(Block.term)
		if Ds then
			for _, Reg in cipairs(Ds) do
				Def[Reg] = true
			end
		end
		Block.use, Block.def = Use, Def
		Block.liveIn, Block.liveOut = {}, {}
		Block.loArr, Block.liArr = nil, nil
		Block._clean = false
	end
	local Changed = true
	while Changed do
		Changed = false
		for Bi = #Blocks, 1, -1 do
			local Block = Blocks[Bi]
			local Out = Block.liveOut
			for _, Str in cipairs(Block.succs) do
				for Reg in cpairs(Str.liveIn) do
					if not Out[Reg] then
						Out[Reg] = true
						Changed = true
					end
				end
			end
			local Inn = Block.liveIn
			for Reg in cpairs(Block.use) do
				if not Inn[Reg] then
					Inn[Reg] = true
					Changed = true
				end
			end
			for Reg in cpairs(Out) do
				if not Block.def[Reg] and not Inn[Reg] then
					Inn[Reg] = true
					Changed = true
				end
			end
		end
	end
end

function ComputeLiveness(Cfg)
	local Blocks = LiveBlocks(Cfg)
	local NextByte = #Blocks
	if Cfg.liveHash then
		return ComputeLivenessSparse(Cfg, Blocks)
	end
	local Exit = Cfg.liveW or (cbit32rshift((Cfg.maxStack or 255) + 8, 5) + 1)
	local Use, Def = LiveUseDef(Blocks, NextByte, Exit)
	while not Use do
		local Need = cbit32rshift(Def, 5) + 1
		if Def < 0 or Def >= 0x7FFFFFFF or Need > 64 or Need <= Exit then
			return ComputeLivenessSparse(Cfg, Blocks)
		end
		Exit = Need
		Use, Def = LiveUseDef(Blocks, NextByte, Exit)
	end
	Cfg.liveW = Exit
	local Size = NextByte * Exit

	local Lin, Lout = ctablecreate(Size, 0), ctablecreate(Size, 0)
	local Changed = true
	while Changed do
		Changed = false
		local Back = false
		for Bi = NextByte, 1, -1 do
			local Block = Blocks[Bi]
			local Base = (Bi - 1) * Exit
			local Succs = Block.succs
			for Si = 1, #Succs do
				local Slid = Succs[Si].lid
				if Slid <= Bi then
					Back = true
				end
				local Sbase = (Slid - 1) * Exit
				for Word = 1, Exit do
					local Value = Lin[Sbase + Word]
					if Value ~= 0 then
						local Object = Lout[Base + Word]
						local Nv = cbit32bor(Object, Value)
						if Nv ~= Object then
							Lout[Base + Word] = Nv
							Changed = true
						end
					end
				end
			end
			for Word = 1, Exit do
				local Index = Base + Word
				local Cur = Lin[Index]
				local Nv = cbit32bor(Cur, cbit32bor(Use[Index], cbit32band(Lout[Index], cbit32bnot(Def[Index]))))
				if Nv ~= Cur then
					Lin[Index] = Nv
					Changed = true
				end
			end
		end
		if not Back then
			break
		end
	end

	for Bi = 1, NextByte do
		local Block = Blocks[Bi]
		local Base = (Bi - 1) * Exit
		local Oa = Block.loArr
		if Oa and Block.liW == Exit then
			local Ob = Block.loOff
			for Word = 1, Exit do
				if Oa[Ob + Word] ~= Lout[Base + Word] then
					Block._clean = false
					break
				end
			end
		else
			Block._clean = false
		end
		Block.loArr, Block.loOff = Lout, Base
		Block.liArr, Block.liOff = Lin, Base
		Block.liW = Exit
	end
end

return {
	ComputeLiveness = ComputeLiveness,
	IsMarker = IsMarker,
	LiveBlocks = LiveBlocks,
	LiveInHas = LiveInHas,
	LiveOutHas = LiveOutHas,
	ReadsOf = ReadsOf,
	RebuildEdges = RebuildEdges,
	TermReadsCached = TermReadsCached,
}
end)()

modules["Debug"] = (function()
local function DbgExpr(Expr)
	local Tag = Expr.t
	if Tag == "R" then
		return (Expr.refcap and "&" or "") .. "R" .. Expr.r
	elseif Tag == "K" then
		if Expr.kind == "str" then
			return cstringformat("%q", Expr.v)
		end
		return ctostring(Expr.v == nil and "nil" or Expr.v)
	elseif Tag == "G" then
		return "G:" .. ctostring(Expr.name)
	elseif Tag == "U" then
		return "U" .. Expr.i
	elseif Tag == "Idx" then
		return DbgExpr(Expr.o) .. "[" .. DbgExpr(Expr.k) .. "]"
	elseif Tag == "Call" then
		local First = {}
		for Index, Node in cipairs(Expr.a) do
			First[Index] = DbgExpr(Node)
		end
		return DbgExpr(Expr.f) .. "(" .. ctableconcat(First, ", ") .. ")" .. (Expr.multi and "*" or "")
	elseif Tag == "MCall" then
		local First = {}
		for Index, Node in cipairs(Expr.a) do
			First[Index] = DbgExpr(Node)
		end
		return DbgExpr(Expr.o) .. ":" .. Expr.n .. "(" .. ctableconcat(First, ", ") .. ")"
	elseif Tag == "Bin" or Tag == "Cmp" then
		return "(" .. DbgExpr(Expr.a) .. " " .. Expr.op .. " " .. DbgExpr(Expr.b) .. ")"
	elseif Tag == "And" then
		return "(" .. DbgExpr(Expr.a) .. " and " .. DbgExpr(Expr.b) .. ")"
	elseif Tag == "Or" then
		return "(" .. DbgExpr(Expr.a) .. " or " .. DbgExpr(Expr.b) .. ")"
	elseif Tag == "Not" then
		return "not " .. DbgExpr(Expr.a)
	elseif Tag == "Neg" then
		return "-" .. DbgExpr(Expr.a)
	elseif Tag == "Len" then
		return "#" .. DbgExpr(Expr.a)
	elseif Tag == "Concat" then
		local First = {}
		for Index, Node in cipairs(Expr.l) do
			First[Index] = DbgExpr(Node)
		end
		return "concat(" .. ctableconcat(First, ", ") .. ")"
	elseif Tag == "Table" then
		local First = {}
		for _, It in cipairs(Expr.items) do
			First[#First + 1] = (It.k and ("[" .. DbgExpr(It.k) .. "]=") or "") .. (It.v and DbgExpr(It.v) or "?")
		end
		return "{" .. ctableconcat(First, ", ") .. "}"
	elseif Tag == "Closure" then
		return "closure<" .. ctostring(Expr.proto and Expr.proto.Source) .. ">"
	elseif Tag == "Vararg" then
		return "..."
	elseif Tag == "IfElse" then
		return "(if " .. DbgExpr(Expr.c) .. " then " .. DbgExpr(Expr.a) .. " else " .. DbgExpr(Expr.b) .. ")"
	elseif Tag == "FNPrep" then
		return "FNPrep(base=" .. Expr.base .. ")"
	elseif Tag == "FNLoop" then
		return "FNLoop(base=" .. Expr.base .. ")"
	elseif Tag == "FGLoop" then
		return "FGLoop(base=" .. Expr.base .. ",nv=" .. Expr.nv .. ")"
	end
	return "?" .. ctostring(Tag)
end

return {
	DbgExpr = DbgExpr,
}
end)()

modules["Inliner"] = (function()
local Debug = modules["Debug"]
local Ir = modules["Ir"]
local Lifter = modules["Lifter"]
local Liveness = modules["Liveness"]

local DbgExpr = Debug.DbgExpr
local Cur = Ir.Cur
local ExprEffect = Ir.ExprEffect
local IsRefLive = Ir.IsRefLive
local IsIdent = Ir.IsIdent
local OwnEffect = Ir.OwnEffect
local StmtEffect = Ir.StmtEffect
local TermDefs = Ir.TermDefs
local TermSuccList = Lifter.TermSuccList
local IsMarker = Liveness.IsMarker
local LiveBlocks = Liveness.LiveBlocks
local LiveOutHas = Liveness.LiveOutHas
local ReadsOf = Liveness.ReadsOf
local RebuildEdges = Liveness.RebuildEdges
local TermReadsCached = Liveness.TermReadsCached

local function PureExpr(Expr)
	local Rd, Wr = ExprEffect(Expr)
	return not Rd and not Wr
end

local function EffCommute(Rd1, Wr1, Rd2, Wr2)
	if Wr1 and (Rd2 or Wr2) then
		return false
	end
	if Rd1 and Wr2 then
		return false
	end
	return true
end

local function EffOf(Str)
	local Item = Str._ef
	if Item == nil then
		local Rd, Wr = StmtEffect(Str)
		Item = (Rd and 1 or 0) + (Wr and 2 or 0)
		Str._ef = Item
	end
	return Item == 1 or Item == 3, Item >= 2
end

local function Invalidate(Str)
	Str._rd = nil
	Str._ef = nil
end

local LocateUse
local LuFound, LuAccR, LuAccW, LuReg, LuRef
local LuC, LuK, LuN, LuR, LuW, LuD

local function LuVisit(Container, Key, Depth)
	local Expr = Container[Key]
	if Expr == nil then
		return
	end
	local Tag = Expr.t
	if Tag == "R" then
		if Expr.r == LuReg then
			LuFound = true
			LuC, LuK, LuN, LuR, LuW, LuD = Container, Key, Expr, LuAccR, LuAccW, Depth
		else
			local Ro = LuRef[Expr.r]
			if Ro ~= nil and (Expr.pc == nil or Ro[Expr.pc] == true) then
				LuAccR = true
			end
		end
		return
	end
	if Tag == "Idx" then
		LuVisit(Expr, "o", Depth)
		if LuFound then
			return
		end
		LuVisit(Expr, "k", Depth)
		if LuFound then
			return
		end
	elseif Tag == "Call" then
		local SavedR, SavedW = LuAccR, LuAccW
		LuVisit(Expr, "f", Depth)
		if LuFound then
			return
		end
		if Expr.fast then
			LuAccR, LuAccW = SavedR, SavedW
		end
		local First = Expr.a
		for Index = 1, #First do
			LuVisit(First, Index, Depth)
			if LuFound then
				return
			end
		end
	elseif Tag == "MCall" then
		LuVisit(Expr, "o", Depth)
		if LuFound then
			return
		end
		local First = Expr.a
		for Index = 1, #First do
			LuVisit(First, Index, Depth)
			if LuFound then
				return
			end
		end
	elseif Tag == "Bin" or Tag == "Cmp" then
		LuVisit(Expr, "a", Depth)
		if LuFound then
			return
		end
		LuVisit(Expr, "b", Depth)
		if LuFound then
			return
		end
	elseif Tag == "And" or Tag == "Or" then
		LuVisit(Expr, "a", Depth)
		if LuFound then
			return
		end
		LuVisit(Expr, "b", Depth + 1)
		if LuFound then
			return
		end
	elseif Tag == "Not" or Tag == "Neg" or Tag == "Len" then
		LuVisit(Expr, "a", Depth)
		if LuFound then
			return
		end
	elseif Tag == "Concat" then
		local Local = Expr.l
		for Index = 1, #Local do
			LuVisit(Local, Index, Depth)
			if LuFound then
				return
			end
		end
	elseif Tag == "Table" then
		local Items = Expr.items
		for Index = 1, #Items do
			local It = Items[Index]
			if It.k then
				LuVisit(It, "k", Depth)
				if LuFound then
					return
				end
			end
			LuVisit(It, "v", Depth)
			if LuFound then
				return
			end
		end
	elseif Tag == "IfElse" then
		LuVisit(Expr, "c", Depth)
		if LuFound then
			return
		end
		LuVisit(Expr, "a", Depth + 1)
		if LuFound then
			return
		end
		LuVisit(Expr, "b", Depth + 1)
		if LuFound then
			return
		end
	elseif Tag == "FNPrep" then
		local Ops = Expr.ops
		for Index = 1, #Ops do
			LuVisit(Ops, Index, Depth)
			if LuFound then
				return
			end
		end
	elseif Tag == "Closure" then
		local Caps = Expr.caps
		for Index = 1, #Caps do
			local Item = Caps[Index]
			if Item.node then
				LuVisit(Item, "node", Depth)
				if LuFound then
					return
				end
			end
		end
	end
	local Rd, Wr = OwnEffect(Expr)
	LuAccR = LuAccR or Rd
	LuAccW = LuAccW or Wr
end

function LocateUse(Target, IsTerm, Reg)
	LuFound, LuAccR, LuAccW, LuReg, LuRef = false, false, false, Reg, Cur.refOpen
	local Key = Target.k
	if IsTerm then
		if Key == "if" then
			LuVisit(Target, "c", 0)
		elseif Key == "ret" then
			local Vals = Target.vals
			for Index = 1, #Vals do
				LuVisit(Vals, Index, 0)
				if LuFound then
					break
				end
			end
		end
	elseif Key == "def" or Key == "mdef" or Key == "call" or Key == "eval" then
		LuVisit(Target, "e", 0)
	elseif Key == "set" then
		local Object = Target.o
		if Object ~= nil and not (Object.t == "R" and Object.r ~= Reg) then
			LuVisit(Target, "o", 0)
		end
		if not LuFound then
			local Kind = Target.key
			if Kind ~= nil and not (Kind.t == "R" and Kind.r ~= Reg) then
				LuVisit(Target, "key", 0)
			end
		end
		if not LuFound then
			LuVisit(Target, "v", 0)
		end
	elseif Key == "setg" or Key == "setu" then
		LuVisit(Target, "v", 0)
	elseif Key == "massign" then
		local Stores = Target.stores
		for Qi = 1, #Stores do
			local St = Stores[Qi]
			if St.o ~= nil then
				LuVisit(St, "o", 0)
				if LuFound then
					break
				end
			end
			if St.key ~= nil then
				LuVisit(St, "key", 0)
				if LuFound then
					break
				end
			end
		end
		if not LuFound then
			local Vals = Target.vals
			for Qi = 1, #Vals do
				LuVisit(Vals, Qi, 0)
				if LuFound then
					break
				end
			end
		end
	elseif Key == "setlist" then
		LuVisit(Target, "o", 0)
		if not LuFound then
			local Vals = Target.vals
			for Index = 1, #Vals do
				LuVisit(Vals, Index, 0)
				if LuFound then
					break
				end
			end
		end
	elseif Key == "ncdef" then
		LuVisit(Target, "o", 0)
	elseif Key == "fgprep" then
		local Ops = Target.ops
		for Index = 1, #Ops do
			LuVisit(Ops, Index, 0)
			if LuFound then
				break
			end
		end
	end
	if not LuFound then
		return nil
	end
	local Item, Kk, Count, Rd, Wr, Data = LuC, LuK, LuN, LuR, LuW, LuD
	LuC, LuN = nil, nil
	return Item, Kk, Count, Rd, Wr, Data
end

local function StmtDefsAny(Str, Set)
	local Key = Str.k
	local Nset = #Set
	if Key == "def" then
		local Data = Str.dst
		for Tail = 1, Nset do
			if Set[Tail] == Data then
				return true
			end
		end
	elseif Key == "mdef" then
		local Ds = Str.dsts
		for Tail = 1, #Ds do
			local Data = Ds[Tail]
			for Pos = 1, Nset do
				if Set[Pos] == Data then
					return true
				end
			end
		end
	elseif Key == "ncdef" then
		local Func, Sr = Str.fnReg, Str.selfReg
		for Tail = 1, Nset do
			local Node = Set[Tail]
			if Node == Func or Node == Sr then
				return true
			end
		end
	end
	return false
end

local function TryInline(Block, Status, Index, Other, Str, Reg)
	local RegE = Str.e
	local IsTerm = Other > #Status
	local Target = IsTerm and Block.term or Status[Other]
	local Lc, Lk, Ln, Lrd, Lwr, Ldepth = LocateUse(Target, IsTerm, Reg)
	if Lc == nil or Ln.noinline then
		return false
	end
	if
		RegE.t == "Table"
		and not IsTerm
		and Lc == Target
		and Lk == "o"
		and (Target.k == "set" or Target.k == "setlist")
	then
		return false
	end
	local RdE, WrE = EffOf(Str)
	if Ldepth > 0 and (RdE or WrE) then
		return false
	end
	if not EffCommute(RdE, WrE, Lrd, Lwr) then
		return false
	end
	if Other - Index > 1 then
		local RegsE = ReadsOf(Str)
		for Key = Index + 1, Other - 1 do
			local Sk = Status[Key]
			if Sk then
				if StmtDefsAny(Sk, RegsE) then
					return false
				end
				if Sk.k == "close" then
					for Z = 1, #RegsE do
						if RegsE[Z] >= Sk.a then
							return false
						end
					end
				else
					local Rdk, Wrk = EffOf(Sk)
					if not EffCommute(RdE, WrE, Rdk, Wrk) then
						return false
					end
				end
			end
		end
	end
	Lc[Lk] = RegE
	Invalidate(Target)
	return true
end

local InlineBlock
local Runr, Bnd, Lastu = ctablecreate(300), ctablecreate(300), ctablecreate(300)
local RLo, RHi = 1, 0
local Failed = {}
local FailedList, FailedN = {}, 0

local function PushStmt(Str, Pos)
	local Key = Str.k
	local RunR, Bnd2, LastU = Runr, Bnd, Lastu
	if Key == "def" then
		local Index = Str.dst + 1
		RunR[Index] = 0
		Bnd2[Index] = true
		if Index < RLo then
			RLo = Index
		end
		if Index > RHi then
			RHi = Index
		end
	elseif Key == "mdef" then
		local Ds = Str.dsts
		for Tail = 1, #Ds do
			local Index = Ds[Tail] + 1
			RunR[Index] = 0
			Bnd2[Index] = true
			if Index < RLo then
				RLo = Index
			end
			if Index > RHi then
				RHi = Index
			end
		end
	elseif Key == "ncdef" then
		local Func = Str.fnReg
		if Func ~= nil then
			local Index = Func + 1
			RunR[Index] = 0
			Bnd2[Index] = true
			if Index < RLo then
				RLo = Index
			end
			if Index > RHi then
				RHi = Index
			end
			local Sr = Str.selfReg
			if Sr ~= nil then
				Index = Sr + 1
				RunR[Index] = 0
				Bnd2[Index] = true
				if Index < RLo then
					RLo = Index
				end
				if Index > RHi then
					RHi = Index
				end
			end
		end
	end
	local Rd = ReadsOf(Str)
	for Tail = 1, #Rd do
		local Index = Rd[Tail] + 1
		RunR[Index] = (RunR[Index] or 0) + 1
		LastU[Index] = Pos
		if Index < RLo then
			RLo = Index
		end
		if Index > RHi then
			RHi = Index
		end
	end
end

local function PushTerm(Tag, Pos)
	local RunR, Bnd2, LastU = Runr, Bnd, Lastu
	local Ds = TermDefs(Tag)
	if Ds then
		for Tail = 1, #Ds do
			local Index = Ds[Tail] + 1
			RunR[Index] = 0
			Bnd2[Index] = true
			if Index < RLo then
				RLo = Index
			end
			if Index > RHi then
				RHi = Index
			end
		end
	end
	local Rd = TermReadsCached(Tag)
	for Tail = 1, #Rd do
		local Index = Rd[Tail] + 1
		RunR[Index] = (RunR[Index] or 0) + 1
		LastU[Index] = Pos
		if Index < RLo then
			RLo = Index
		end
		if Index > RHi then
			RHi = Index
		end
	end
end

local function MoveReads(Str, Gone, UseIdx)
	local RunR, LastU = Runr, Lastu
	local Rd = ReadsOf(Str)
	for Tail = 1, #Rd do
		local Index = Rd[Tail] + 1
		RunR[Index] = (RunR[Index] or 0) + 1
		LastU[Index] = UseIdx
		if Index < RLo then
			RLo = Index
		end
		if Index > RHi then
			RHi = Index
		end
	end
	local Index = Gone + 1
	RunR[Index] = (RunR[Index] or 0) - 1
	if Index < RLo then
		RLo = Index
	end
	if Index > RHi then
		RHi = Index
	end
end

function InlineBlock(Block)
	local Status = Block.stmts
	local Changed = false
	local LiveDirty = false
	local Redo = false
	for Tail = 1, FailedN do
		Failed[FailedList[Tail]] = nil
		FailedList[Tail] = nil
	end
	FailedN = 0
	if RHi - RLo > 4096 then
		Runr, Bnd, Lastu = {}, {}, {}
	else
		for Index = RLo, RHi do
			Runr[Index] = nil
			Bnd[Index] = nil
			Lastu[Index] = nil
		end
	end
	RLo, RHi = 1000000, -1
	local RunR, Bnd2, LastU = Runr, Bnd, Lastu
	local RefOpen = Cur.refOpen

	local NS = #Status
	local Term = Block.term
	PushTerm(Term, NS + 1)

	local Removed = false
	local Index = NS
	while Index >= 1 do
		local Str = Status[Index]
		local Kept = true
		local Sk = Str.k
		if Sk == "def" then
			local SelfCapturing = false
			local Expr = Str.e
			if Expr.t == "Closure" then
				local Caps = Expr.caps
				for Ci = 1, #Caps do
					local Item = Caps[Ci]
					if Item.node and Item.node.r == Str.dst then
						SelfCapturing = true
					end
				end
			end
			local Reg = Str.dst
			local Ro = RefOpen[Reg]
			if not (Ro ~= nil and (Str.pc == nil or Ro[Str.pc] == true)) and not SelfCapturing then
				local Count = RunR[Reg + 1] or 0
				if Count == 1 or Count == 0 then
					local DeadAfter = Bnd2[Reg + 1] or not LiveOutHas(Block, Reg)
					if DeadAfter then
						if Count == 1 then
							local UseIdx = LastU[Reg + 1]
							local Tgt = UseIdx <= NS and Status[UseIdx] or nil
							if TryInline(Block, Status, Index, UseIdx, Str, Reg) then
								MoveReads(Str, Reg, UseIdx)
								Status[Index] = false
								Removed = true
								Kept = false
								Changed = true
								if Tgt and Failed[Tgt] then
									Redo = true
								end
							else
								Failed[Str] = true
								FailedN = FailedN + 1
								FailedList[FailedN] = Str
							end
						else
							if not (Expr.t == "Closure" and Expr.proto ~= nil and IsIdent(Expr.proto.Source or "")) then
								local RdE, WrE = EffOf(Str)
								if not RdE and not WrE then
									Status[Index] = false
									Removed = true
									Kept = false
									Changed = true
									LiveDirty = true
								elseif Expr.t == "Call" or Expr.t == "MCall" then
									Status[Index] = { k = "call", e = Expr, pc = Str.pc, _rd = nil, _ef = nil }
									Changed = true
								end
							end
						end
					end
				end
			end
		elseif Sk == "ncdef" and not IsRefLive(Str.fnReg, Str.pc) and not IsRefLive(Str.selfReg, Str.pc) then
			local RegA, A1 = Str.fnReg, Str.selfReg
			local CntF, CntS = RunR[RegA + 1] or 0, RunR[A1 + 1] or 0
			local UseF = CntF == 1 and LastU[RegA + 1] or nil
			local UseIdx = (UseF ~= nil and CntS == 1 and UseF == LastU[A1 + 1]) and UseF or nil
			local Fusable = UseIdx ~= nil
				and (Bnd2[RegA + 1] or not LiveOutHas(Block, RegA))
				and (Bnd2[A1 + 1] or not LiveOutHas(Block, A1))
			local Fused = false
			if Fusable then
				local IsTerm = UseIdx > NS
				local Target = IsTerm and Term or Status[UseIdx]
				local Lc, _, Ln, Lrd, Lwr, Ldepth = LocateUse(Target, IsTerm, RegA)
				if Lc ~= nil and not Ln.noinline and Lc.f == Ln and Lc.t == "Call" then
					local Call = Lc
					local A12 = Call.a[1]
					if A12 and A12.t == "R" and A12.r == A1 and not A12.noinline then
						local RdE, WrE = ExprEffect(Str.o)
						local Okk = true
						if Ldepth > 0 and (RdE or WrE) then
							Okk = false
						end
						if Okk and not EffCommute(RdE, WrE, Lrd, Lwr) then
							Okk = false
						end
						if Okk then
							if UseIdx - Index > 1 then
								local RegsE = ReadsOf(Str)
								for Key = Index + 1, UseIdx - 1 do
									local Sk2 = Status[Key]
									if Sk2 then
										if StmtDefsAny(Sk2, RegsE) then
											Okk = false
										end
										local Rdk, Wrk = EffOf(Sk2)
										if not EffCommute(RdE, WrE, Rdk, Wrk) then
											Okk = false
										end
									end
								end
							end
						end
						if Okk then
							local Args = {}
							for Tail = 2, #Call.a do
								Args[#Args + 1] = Call.a[Tail]
							end
							Call.t = "MCall"
							Call.o = Str.o
							Call.n = Str.name
							Call.f = nil
							Call.a = Args
							Invalidate(Target)
							MoveReads(Str, RegA, UseIdx)
							local Ia = A1 + 1
							RunR[Ia] = (RunR[Ia] or 0) - 1
							if Ia < RLo then
								RLo = Ia
							end
							if Ia > RHi then
								RHi = Ia
							end
							local Tgt = not IsTerm and Target or nil
							Status[Index] = false
							Removed = true
							Kept = false
							Changed = true
							Fused = true
							if Tgt and Failed[Tgt] then
								Redo = true
							end
						end
					end
				end
			end
			if Fusable and not Fused then
				Failed[Str] = true
				FailedN = FailedN + 1
				FailedList[FailedN] = Str
			end
		end
		if Kept then
			PushStmt(Status[Index], Index)
		end
		Index = Index - 1
	end
	if Removed then
		local Write = 0
		for Read = 1, NS do
			local Item = Status[Read]
			if Item then
				Write = Write + 1
				Status[Write] = Item
			end
		end
		for Clear = Write + 1, NS do
			Status[Clear] = nil
		end
	end
	return Changed, LiveDirty, not Redo
end

local function NormalizeDegenerate(Cfg)
	local Changed = false
	for _, Block in cipairs(LiveBlocks(Cfg)) do
		local Tag = Block.term
		if Tag.k == "if" and Tag.t == Tag.f and not IsMarker(Tag.c) then
			local Item = Tag.c
			if Item.t == "Call" or Item.t == "MCall" then
				Block.stmts[#Block.stmts + 1] = { k = "call", e = Item }
			elseif not PureExpr(Item) then
				Block.stmts[#Block.stmts + 1] = { k = "eval", e = Item }
			end
			Block.term = { k = "goto", to = Tag.t }
			Block._clean = false
			Changed = true
		end
	end
	return Changed
end

local function MergeBlocks(Cfg)
	local Changed = false
	for _, First in cipairs(LiveBlocks(Cfg)) do
		if not First.dead then
			while First.term.k == "goto" do
				local Bb = First.term.to
				if Bb == First or Bb == Cfg.entry or #Bb.preds ~= 1 or Bb.dead then
					break
				end
				for _, Str in cipairs(Bb.stmts) do
					First.stmts[#First.stmts + 1] = Str
				end
				First.term = Bb.term
				Bb.dead = true
				First._clean = false
				Changed = true
				First.succs = TermSuccList(First.term)
				for _, Str in cipairs(First.succs) do
					for Pi, Pos in cipairs(Str.preds) do
						if Pos == Bb then
							Str.preds[Pi] = First
						end
					end
				end
			end
		end
	end
	if Changed then
		RebuildEdges(Cfg)
	end
	return Changed
end

local function RetargetPreds(Cfg, From, To)
	for _, Block in cipairs(LiveBlocks(Cfg)) do
		local Tag = Block.term
		if Tag.k == "goto" then
			if Tag.to == From then
				Tag.to = To
			end
		elseif Tag.k == "if" then
			if Tag.t == From then
				Tag.t = To
			end
			if Tag.f == From then
				Tag.f = To
			end
		end
	end
end

local function NormalizeBlocks(Cfg)
	local Changed = false
	local Live = LiveBlocks(Cfg)
	local RetBlocks = 0
	for Bi = 1, #Live do
		local Block = Live[Bi]
		if #Block.stmts == 0 and Block.term.k == "ret" then
			RetBlocks = RetBlocks + 1
		end
	end
	if RetBlocks >= 2 then
		local Canon = {}
		for _, Block in cipairs(Live) do
			if not Block.dead and #Block.stmts == 0 and Block.term.k == "ret" then
				local Parts = {}
				for Index, Value in cipairs(Block.term.vals) do
					Parts[Index] = DbgExpr(Value)
				end
				local Key = ctableconcat(Parts, "|") .. "#" .. ctostring(#Block.term.vals)
				local Item = Canon[Key]
				if not Item then
					Canon[Key] = Block
				elseif Item ~= Block and Block ~= Cfg.entry then
					RetargetPreds(Cfg, Block, Item)
					Changed = true
				end
			end
		end
	end
	for _, Block in cipairs(Live) do
		if
			not Block.dead
			and Block ~= Cfg.entry
			and #Block.stmts == 0
			and Block.term.k == "goto"
			and Block.term.to ~= Block
		then
			local To = Block.term.to
			local Seen, Cur = { [Block] = true }, To
			local Ok = true
			while Cur.term.k == "goto" and #Cur.stmts == 0 and Cur ~= Cfg.entry do
				if Seen[Cur] then
					Ok = false
					break
				end
				Seen[Cur] = true
				Cur = Cur.term.to
			end
			if Ok then
				local HasPred = false
				for _, Pos in cipairs(Block.preds or {}) do
					HasPred = true
				end
				if HasPred then
					RetargetPreds(Cfg, Block, To)
					Changed = true
				end
			end
		end
	end
	if Changed then
		RebuildEdges(Cfg)
		for _, Block in cipairs(LiveBlocks(Cfg)) do
			Block._clean = false
		end
	end
	return Changed
end

return {
	EffCommute = EffCommute,
	EffOf = EffOf,
	InlineBlock = InlineBlock,
	Invalidate = Invalidate,
	MergeBlocks = MergeBlocks,
	NormalizeBlocks = NormalizeBlocks,
	NormalizeDegenerate = NormalizeDegenerate,
	StmtDefsAny = StmtDefsAny,
}
end)()

modules["Simplifier"] = (function()
local Inliner = modules["Inliner"]
local Ir = modules["Ir"]
local Lifter = modules["Lifter"]
local Liveness = modules["Liveness"]

local InlineBlock = Inliner.InlineBlock
local Invalidate = Inliner.Invalidate
local MergeBlocks = Inliner.MergeBlocks
local NormalizeBlocks = Inliner.NormalizeBlocks
local NormalizeDegenerate = Inliner.NormalizeDegenerate
local ExprReads = Ir.ExprReads
local ForEachChild2 = Ir.ForEachChild2
local ForEachStmtExpr = Ir.ForEachStmtExpr
local ForEachTermExpr = Ir.ForEachTermExpr
local IsRefLive = Ir.IsRefLive
local KNil = Ir.KNil
local Neg = Ir.Neg
local TermSuccList = Lifter.TermSuccList
local ComputeLiveness = Liveness.ComputeLiveness
local IsMarker = Liveness.IsMarker
local LiveBlocks = Liveness.LiveBlocks
local LiveInHas = Liveness.LiveInHas
local RebuildEdges = Liveness.RebuildEdges

local function FoldUsable(Head, Middle, entry)
	return Middle ~= Head
		and Middle ~= entry
		and not Middle.dead
		and Middle.term.k == "if"
		and not IsMarker(Middle.term.c)
		and #Middle.stmts == 0
		and #Middle.preds == 1
		and Middle.preds[1] == Head
		and Middle.term.t ~= Middle.term.f
end

local function PatchEdgesAfterFold(Cfg, Ord, Head, Middle, Last, Exit)
	Cfg._live = nil
	Head.succs = TermSuccList(Head.term)
	local Zp = Last.preds
	for Tail = 1, #Zp do
		if Zp[Tail] == Middle then
			ctableremove(Zp, Tail)
			break
		end
	end
	local Preds, Count = Exit.preds, 0
	local Xo, Placed = Ord[Head], false
	local Out = ctablecreate(#Preds)
	for Index = 1, #Preds do
		local Pos = Preds[Index]
		if Pos ~= Middle then
			if not Placed and Pos ~= Head and Ord[Pos] > Xo then
				Count = Count + 1
				Out[Count] = Head
				Placed = true
			end
			if Pos == Head then
				Placed = true
			end
			Count = Count + 1
			Out[Count] = Pos
		end
	end
	if not Placed then
		Out[Count + 1] = Head
	end
	Exit.preds = Out
	Middle.preds = {}
	Middle.succs = {}
	Middle.reach = false
end

local function FoldConditions(Cfg)
	local ChangedAny = false
	local Blocks = Cfg.blocks
	local NextByte = #Blocks
	local Ord
	local Index = 0
	while Index < NextByte do
		Index = Index + 1
		local Head = Blocks[Index]
		if not Head.dead and Head.term.k == "if" and not IsMarker(Head.term.c) and Head.term.t ~= Head.term.f then
			local Tm = Head.term
			local Yt, Yf = Tm.t, Tm.f
			local Did = false
			local Middle, Last, Exit
			if FoldUsable(Head, Yt, Cfg.entry) then
				Middle = Yt
				if Middle.term.f == Tm.f then
					Head.term =
						{ k = "if", c = { t = "And", a = Tm.c, b = Middle.term.c }, t = Middle.term.t, f = Tm.f }
					Last, Exit = Tm.f, Middle.term.t
					Did = true
				elseif Middle.term.t == Tm.f then
					Head.term =
						{ k = "if", c = { t = "Or", a = Neg(Tm.c), b = Middle.term.c }, t = Tm.f, f = Middle.term.f }
					Last, Exit = Tm.f, Middle.term.f
					Did = true
				end
				if Did then
					Middle.dead = true
				end
			end
			if not Did and FoldUsable(Head, Yf, Cfg.entry) then
				Middle = Yf
				if Middle.term.t == Tm.t then
					Head.term = { k = "if", c = { t = "Or", a = Tm.c, b = Middle.term.c }, t = Tm.t, f = Middle.term.f }
					Last, Exit = Tm.t, Middle.term.f
					Did = true
				elseif Middle.term.f == Tm.t then
					Head.term =
						{ k = "if", c = { t = "And", a = Neg(Tm.c), b = Middle.term.c }, t = Middle.term.t, f = Tm.t }
					Last, Exit = Tm.t, Middle.term.t
					Did = true
				end
				if Did then
					Middle.dead = true
				end
			end
			if Did then
				Head._rd = nil
				Head._clean = false
				ChangedAny = true
				if Middle == Cfg.entry or Cfg.entry.dead then
					RebuildEdges(Cfg)
					Index = 0
				else
					if not Ord then
						Ord = {}
						for Key = 1, NextByte do
							Ord[Blocks[Key]] = Key
						end
					end
					local First = Index
					local Xp = Head.preds
					for Key = 1, #Xp do
						local Pos = Xp[Key]
						if not Pos.dead and Ord[Pos] < First then
							First = Ord[Pos]
						end
					end
					PatchEdgesAfterFold(Cfg, Ord, Head, Middle, Last, Exit)
					Index = First - 1
				end
			end
		end
	end
	return ChangedAny
end

local function IsBoolish(Expr)
	return Expr.t == "Cmp" or Expr.t == "Not"
end

local ReadsReg = ExprReads

local function SingleDefBlock(Middle)
	return #Middle.stmts == 1 and Middle.stmts[1].k == "def" and Middle.term.k == "goto"
end

local function PatchEdgesAfterCollapse(Cfg, Ord, Head, M, Dead1, Dead2)
	Cfg._live = nil
	Head.succs = { M }
	local Preds, Count = M.preds, 0
	local Xo, Placed = Ord[Head], false
	local Out = {}
	for Index = 1, #Preds do
		local Pos = Preds[Index]
		if Pos ~= Dead1 and Pos ~= Dead2 then
			if not Placed and Pos ~= Head and Ord[Pos] > Xo then
				Count = Count + 1
				Out[Count] = Head
				Placed = true
			end
			if Pos == Head then
				Placed = true
			end
			Count = Count + 1
			Out[Count] = Pos
		end
	end
	if not Placed then
		Out[Count + 1] = Head
	end
	M.preds = Out
	for _, Data in cipairs({ Dead1, Dead2 }) do
		Data.preds = {}
		Data.succs = {}
		Data.reach = false
	end
end

local function CollapseDiamonds(Cfg)
	local ChangedAny = false
	local Ord, PM, PDead1, PDead2
	local Src = LiveBlocks(Cfg)
	local List = ctablecreate(#Src)
	for Key = 1, #Src do
		List[Key] = Src[Key]
	end
	local Index = 0
	while Index < #List do
		Index = Index + 1
		local Head = List[Index]
		if not Head.dead and Head.term.k == "if" and not IsMarker(Head.term.c) and Head.term.t ~= Head.term.f then
			local Tm = Head.term
			local Did = false
			for Side = 1, 2 do
				local Middle = (Side == 1) and Tm.t or Tm.f
				local M = (Side == 1) and Tm.f or Tm.t
				if
					Middle ~= Head
					and Middle ~= Cfg.entry
					and Middle ~= M
					and not Middle.dead
					and #Middle.preds == 1
					and SingleDefBlock(Middle)
					and Middle.term.to == M
					and M ~= Head
				then
					local Ydef = Middle.stmts[1]
					local Reg = Ydef.dst
					local Last = Head.stmts[#Head.stmts]
					if
						Last
						and Last.k == "def"
						and Last.dst == Reg
						and not IsRefLive(Reg, Last.pc)
						and not ReadsReg(Ydef.e, Reg)
					then
						local Enter = (Side == 1) and Tm.c or Neg(Tm.c)
						local V1, E2 = Last.e, Ydef.e
						local NewE
						if Enter.t == "R" and Enter.r == Reg then
							NewE = { t = "And", a = V1, b = E2 }
						elseif Enter.t == "Not" and Enter.a.t == "R" and Enter.a.r == Reg then
							NewE = { t = "Or", a = V1, b = E2 }
						elseif V1.t == "K" and V1.kind == "bool" and IsBoolish(Enter) and not ReadsReg(Enter, Reg) then
							if V1.v == false then
								NewE = { t = "And", a = Enter, b = E2 }
							else
								NewE = { t = "Or", a = Neg(Enter), b = E2 }
							end
						end
						if NewE then
							Last.e = NewE
							Invalidate(Last)
							Head.term = { k = "goto", to = M }
							Middle.dead = true
							PM, PDead1, PDead2 = M, Middle, nil
							Did = true
							break
						end
					end
				end
			end
			if not Did then
				local T, Fb = Tm.t, Tm.f
				if
					T ~= Head
					and Fb ~= Head
					and not T.dead
					and not Fb.dead
					and T ~= Cfg.entry
					and Fb ~= Cfg.entry
					and #T.preds == 1
					and #Fb.preds == 1
					and SingleDefBlock(T)
					and SingleDefBlock(Fb)
					and T.term.to == Fb.term.to
					and T.term.to ~= Head
					and T.stmts[1].dst == Fb.stmts[1].dst
					and not IsRefLive(T.stmts[1].dst, T.stmts[1].pc)
				then
					local Reg = T.stmts[1].dst
					local M = T.term.to
					local Vt, Ve = T.stmts[1].e, Fb.stmts[1].e
					local Item = Tm.c
					local NewE
					if Vt.t == "K" and Vt.kind == "bool" and Ve.t == "K" and Ve.kind == "bool" and Vt.v ~= Ve.v then
						if Vt.v == true then
							if IsBoolish(Item) then
								NewE = Item
							else
								NewE = { t = "IfElse", c = Item, a = Vt, b = Ve }
							end
						else
							NewE = Neg(Item)
						end
					else
						NewE = { t = "IfElse", c = Item, a = Vt, b = Ve }
					end
					Head.stmts[#Head.stmts + 1] = {
						k = "def",
						dst = Reg,
						e = NewE,
						pc = T.stmts[1].pc,
						_rd = nil,
						_ef = nil,
						did = nil,
						dvar = nil,
					}
					Head.term = { k = "goto", to = M }
					T.dead = true
					Fb.dead = true
					PM, PDead1, PDead2 = M, T, Fb
					Did = true
				end
			end
			if Did then
				Head._clean = false
				ChangedAny = true
				if not Ord then
					Ord = {}
					for Key, Block in cipairs(Cfg.blocks) do
						Ord[Block] = Key
					end
				end
				local First = Ord[Head]
				for _, Ps in cipairs({ Head.preds, PM.preds }) do
					for Key = 1, #Ps do
						local Pos = Ps[Key]
						if not Pos.dead and Ord[Pos] < First then
							First = Ord[Pos]
						end
					end
				end
				PatchEdgesAfterCollapse(Cfg, Ord, Head, PM, PDead1, PDead2)
				for _, Data in cipairs({ PDead1, PDead2 }) do
					local Lo, Hi, Od = 1, #List, Ord[Data]
					while Lo < Hi do
						local Mid = (Lo + Hi) // 2
						if Ord[List[Mid]] < Od then
							Lo = Mid + 1
						else
							Hi = Mid
						end
					end
					ctableremove(List, Lo)
				end
				local Lo, Hi = 1, #List + 1
				while Lo < Hi do
					local Mid = (Lo + Hi) // 2
					if Ord[List[Mid]] < First then
						Lo = Mid + 1
					else
						Hi = Mid
					end
				end
				Index = Lo - 1
			end
		end
	end
	return ChangedAny
end

local function FoldValueTests(Cfg)
	for _, Proto in cipairs(LiveBlocks(Cfg)) do
		if not Proto.dead and Proto.term.k == "if" and not IsMarker(Proto.term.c) and Proto.term.t ~= Proto.term.f then
			local Tm = Proto.term
			for Side = 1, 2 do
				local Head = (Side == 1) and Tm.t or Tm.f
				local Last = (Side == 1) and Tm.f or Tm.t
				if
					Head ~= Proto
					and Head ~= Cfg.entry
					and Head ~= Last
					and not Head.dead
					and #Head.preds == 1
					and Head.preds[1] == Proto
					and #Head.stmts == 1
					and Head.stmts[1].k == "def"
					and Head.term.k == "if"
					and not IsMarker(Head.term.c)
					and Head.term.t ~= Head.term.f
				then
					local Data = Head.stmts[1]
					local Reg = Data.dst
					local C2 = Head.term.c
					local TestsR = (C2.t == "R" and C2.r == Reg)
					local TestsNotR = (C2.t == "Not" and C2.a.t == "R" and C2.a.r == Reg)
					if
						(TestsR or TestsNotR)
						and not IsRefLive(Reg, Data.pc)
						and not LiveInHas(Last, Reg)
						and not ReadsReg(Data.e, Reg)
					then
						local T2, F2 = Head.term.t, Head.term.f
						local FailIsTrueEdge = (T2 == Last)
						local FailIsFalseEdge = (F2 == Last)
						if FailIsTrueEdge ~= FailIsFalseEdge then
							local Enter = (Side == 1) and Tm.c or Neg(Tm.c)
							local KeepWhenTruthy
							if TestsR then
								KeepWhenTruthy = FailIsFalseEdge
							else
								KeepWhenTruthy = FailIsTrueEdge
							end
							local F
							if KeepWhenTruthy then
								F = { t = "And", a = Enter, b = Data.e }
							else
								F = { t = "Or", a = Neg(Enter), b = Data.e }
							end
							Proto.stmts[#Proto.stmts + 1] = {
								k = "def",
								dst = Reg,
								e = F,
								pc = Data.pc,
								_rd = nil,
								_ef = nil,
								did = nil,
								dvar = nil,
							}
							Proto.term = { k = "if", c = C2, t = T2, f = F2, pc = Head.term.pc }
							Proto._clean = false
							Head.dead = true
							RebuildEdges(Cfg)
							return true
						end
					end
				end
			end
		end
	end
	return false
end

local function FoldTables(Cfg)
	local Changed = false
	for _, Block in cipairs(LiveBlocks(Cfg)) do
		local Status = Block.stmts
		local NS = #Status
		local Write = 0
		local Index = 1
		while Index <= NS do
			local Str = Status[Index]
			Write = Write + 1
			if Write ~= Index then
				Status[Write] = Str
			end
			if Str.k == "def" and Str.e.t == "Table" and not IsRefLive(Str.dst, Str.pc) then
				local Reg = Str.dst
				local Tbl = Str.e
				local Items = Tbl.items
				local PendingMap = nil
				local AbsorbedAny = false
				local Other = Index + 1
				while Other <= NS do
					local St = Status[Other]
					local Absorbed = false
					if
						St.k == "set"
						and St.o.t == "R"
						and St.o.r == Reg
						and not ReadsReg(St.key, Reg)
						and not ReadsReg(St.v, Reg)
					then
						local Key = St.key
						local Filled = false
						if Tbl.template and Key.t == "K" and Key.kind == "str" then
							local NItems = #Items
							if NItems > 8 then
								if not PendingMap then
									PendingMap = {}
									for Pi = 1, NItems do
										local It = Items[Pi]
										if It.pending and not PendingMap[It.k.v] then
											PendingMap[It.k.v] = It
										end
									end
								end
								local Hit = PendingMap[Key.v]
								if Hit and Hit.pending then
									Hit.v = St.v
									Hit.pending = false
									PendingMap[Key.v] = nil
									Filled = true
								end
							else
								for Pi = 1, NItems do
									local It = Items[Pi]
									if It.pending and It.k.v == Key.v then
										It.v = St.v
										It.pending = false
										Filled = true
										break
									end
								end
							end
						end
						if not Filled then
							Items[#Items + 1] = { k = Key, v = St.v }
						end
						Absorbed = true
					elseif St.k == "setlist" and St.o.t == "R" and St.o.r == Reg then
						local Vals = St.vals
						local Clean = true
						for Vi = 1, #Vals do
							if ReadsReg(Vals[Vi], Reg) then
								Clean = false
								break
							end
						end
						if Clean then
							for Vi = 1, #Vals do
								Items[#Items + 1] = { v = Vals[Vi] }
							end
							Absorbed = true
						end
					end
					if not Absorbed then
						break
					end
					AbsorbedAny = true
					Other = Other + 1
				end
				if AbsorbedAny then
					Invalidate(Str)
					Block._clean = false
					Changed = true
					Index = Other - 1
				end
			end
			Index = Index + 1
		end
		if Write < NS then
			for Clear = Write + 1, NS do
				Status[Clear] = nil
			end
		end
	end
	return Changed
end

local FinalizeTables

local function FixPendingTables(Expr)
	if Expr.t == "Table" then
		local Items = Expr.items
		for Index = 1, #Items do
			local It = Items[Index]
			if It.pending then
				It.v = KNil()
				It.pending = false
			end
		end
	end
	ForEachChild2(Expr, FixPendingTables)
end

function FinalizeTables(Cfg)
	local List = Cfg.pendingTables
	if List then
		for Ti = 1, #List do
			local Items = List[Ti].items
			for Index = 1, #Items do
				local It = Items[Index]
				if It.pending then
					It.v = KNil()
					It.pending = false
				end
			end
		end
		return
	end
	local Blocks = LiveBlocks(Cfg)
	for Bi = 1, #Blocks do
		local Block = Blocks[Bi]
		local Stmts = Block.stmts
		for Index = 1, #Stmts do
			ForEachStmtExpr(Stmts[Index], FixPendingTables)
		end
		ForEachTermExpr(Block.term, FixPendingTables)
	end
end

local SimplifyCFG

function SimplifyCFG(Cfg)
	RebuildEdges(Cfg)
	local Iter = 0
	local LiveStale = true
	while true do
		Iter = Iter + 1
		if Iter > 200 then
			break
		end
		local Changed = false
		if NormalizeDegenerate(Cfg) then
			Changed = true
			LiveStale = true
			RebuildEdges(Cfg)
		end
		if NormalizeBlocks(Cfg) then
			Changed = true
			LiveStale = true
		end
		if LiveStale then
			ComputeLiveness(Cfg)
			LiveStale = false
		end
		local Live = LiveBlocks(Cfg)
		for Bi = 1, #Live do
			local Block = Live[Bi]
			if not Block._clean then
				local Ch, LiveDirty, Settled = InlineBlock(Block)
				if Ch then
					Changed = true
					if LiveDirty then
						LiveStale = true
					end
					Block._clean = Settled
				else
					Block._clean = true
				end
			end
		end
		if FoldTables(Cfg) then
			Changed = true
			LiveStale = true
		end
		if MergeBlocks(Cfg) then
			Changed = true
			LiveStale = true
		end
		if FoldConditions(Cfg) then
			Changed = true
			LiveStale = true
		end
		if CollapseDiamonds(Cfg) then
			Changed = true
			LiveStale = true
		end
		if not Changed and FoldValueTests(Cfg) then
			Changed = true
			LiveStale = true
		end
		if not Changed then
			break
		end
	end
	FinalizeTables(Cfg)
end

return {
	SimplifyCFG = SimplifyCFG,
}
end)()

modules["Webs"] = (function()
local Ir = modules["Ir"]
local Liveness = modules["Liveness"]

local ForEachChild2 = Ir.ForEachChild2
local ForEachStmtExpr = Ir.ForEachStmtExpr
local ForEachTermExpr = Ir.ForEachTermExpr
local LiveBlocks = Liveness.LiveBlocks

local function BuildWebs(Cfg, Proto)
	local Blocks = LiveBlocks(Cfg)
	local Nparams = Proto.NumParams or 0

	local Defs = {}
	local UnionFind = {}
	local function Find(X)
		while UnionFind[X] ~= X do
			UnionFind[X] = UnionFind[UnionFind[X]]
			X = UnionFind[X]
		end
		return X
	end
	local function Union(First, Block)
		First, Block = Find(First), Find(Block)
		if First ~= Block then
			UnionFind[Block] = First
		end
	end
	local function NewDef(Reg2, Info)
		local Id = #Defs + 1
		Info.id = Id
		Info.reg = Reg2
		Defs[Id] = Info
		UnionFind[Id] = Id
		return Id
	end

	local EntryDef = {}
	local function GetEntryDef(Reg2)
		local Data = EntryDef[Reg2]
		if not Data then
			Data = NewDef(Reg2, { entry = true, param = (Reg2 < Nparams) })
			EntryDef[Reg2] = Data
		end
		return Data
	end
	for Reg = 0, Nparams - 1 do
		GetEntryDef(Reg)
	end

	local ExposedByReg = {}
	local LastDef = {}
	local RefCaps = {}

	local function UseNode(Block, Cur, Node, Where)
		if Node.selfcap then
			return
		end
		local Data = Cur[Node.r]
		if Data then
			Node.var = Data
			if Node.refcap then
				RefCaps[#RefCaps + 1] = { block = Block, idx = Where, reg = Node.r, node = Node }
			end
		else
			Node.var = nil
			local Local = ExposedByReg[Node.r]
			if not Local then
				Local = {}
				ExposedByReg[Node.r] = Local
			end
			local Count = #Local
			Local[Count + 1] = Block
			Local[Count + 2] = Node
			if Node.refcap then
				RefCaps[#RefCaps + 1] = { block = Block, idx = Where, reg = Node.r, node = Node }
			end
		end
	end
	local WB, WCur, WWhere
	local function WalkExpr(Expr)
		if Expr.t == "R" then
			UseNode(WB, WCur, Expr, WWhere)
			return
		end
		ForEachChild2(Expr, WalkExpr)
	end

	for BIdx = 1, #Blocks do
		local Block = Blocks[BIdx]
		local Cur = {}
		for Idx, Str in cipairs(Block.stmts) do
			if Str.k == "def" and Str.e.t == "Closure" then
				for _, Item in cipairs(Str.e.caps) do
					if Item.node and Item.node.r == Str.dst then
						Item.node.selfcap = true
					end
				end
			end
			WB, WCur, WWhere = Block, Cur, Idx
			ForEachStmtExpr(Str, WalkExpr)
			if Str.k == "def" then
				local Data = NewDef(Str.dst, { stmt = Str, block = Block, idx = Idx, pc = Str.pc, id = nil, reg = nil })
				Str.did = Data
				Cur[Str.dst] = Data
				if Str.e.t == "Closure" then
					for _, Item in cipairs(Str.e.caps) do
						if Item.node and Item.node.selfcap then
							Item.node.var = Data
							if Item.node.refcap then
								RefCaps[#RefCaps + 1] =
									{ block = Block, idx = Idx, reg = Item.node.r, node = Item.node }
							end
						end
					end
				end
			elseif Str.k == "mdef" then
				Str.dids = {}
				for Tail, Reg in cipairs(Str.dsts) do
					local Data = NewDef(
						Reg,
						{ stmt = Str, block = Block, idx = Idx, pc = Str.pc, slot = Tail, id = nil, reg = nil }
					)
					Str.dids[Tail] = Data
					Cur[Reg] = Data
				end
			elseif Str.k == "ncdef" then
				local D1 = NewDef(
					Str.fnReg,
					{ stmt = Str, block = Block, idx = Idx, pc = Str.pc, slot = 1, id = nil, reg = nil }
				)
				local D2 = NewDef(
					Str.selfReg,
					{ stmt = Str, block = Block, idx = Idx, pc = Str.pc, slot = 2, id = nil, reg = nil }
				)
				Str.didF, Str.didS = D1, D2
				Cur[Str.fnReg] = D1
				Cur[Str.selfReg] = D2
			end
		end
		local Tag = Block.term
		local Where = #Block.stmts + 1
		WB, WCur, WWhere = Block, Cur, Where
		ForEachTermExpr(Tag, WalkExpr)
		if Tag.k == "if" and Tag.c.t == "FNLoop" then
			local Node = { t = "R", r = Tag.c.base + 2 }
			Tag.c.idxNode = Node
			UseNode(Block, Cur, Node, Where)
		end
		if Tag.k == "if" then
			local Item = Tag.c
			if Item.t == "FNPrep" or Item.t == "FNLoop" then
				local Data = NewDef(Item.base + 2, { term = Tag, block = Block, pc = Tag.pc, loopvar = true })
				Item.did = Data
				Cur[Item.base + 2] = Data
			elseif Item.t == "FGLoop" then
				Item.dids = {}
				for Tail = 1, Item.nv do
					local Data = NewDef(
						Item.base + 2 + Tail,
						{ term = Tag, block = Block, pc = Tag.pc, loopvar = true, slot = Tail }
					)
					Item.dids[Tail] = Data
					Cur[Item.base + 2 + Tail] = Data
				end
			end
		end
		LastDef[BIdx] = Cur
	end

	local RegList = {}
	for Reg in cpairs(ExposedByReg) do
		RegList[#RegList + 1] = Reg
	end
	ctablesort(RegList)
	local Nbl = #Blocks
	for Bi = 1, Nbl do
		Blocks[Bi].webIdx = Bi
	end
	local EntryBlock = Cfg.entry
	for _, Reg in cipairs(RegList) do
		local Ed = GetEntryDef(Reg)
		local Recs = ExposedByReg[Reg]
		local Ids, Key = { Ed }, 1
		for Bi = 1, Nbl do
			local Ld = LastDef[Bi][Reg]
			if Ld then
				Key = Key + 1
				Ids[Key] = Ld
			end
		end
		if Key == 1 then
			for Ri = 2, #Recs, 2 do
				Recs[Ri].var = Ed
			end
		else
			ctablesort(Ids)
			local Pos = {}
			for Tail = 1, Key do
				Pos[Ids[Tail]] = Tail - 1
			end
			local Exit = cbit32rshift(Key - 1, 5) + 1
			local Size = Nbl * Exit
			local Inn, DefOut = ctablecreate(Size, 0), ctablecreate(Size, 0)
			local IsDef = ctablecreate(Nbl, false)
			for Bi = 1, Nbl do
				local Ld = LastDef[Bi][Reg]
				if Ld then
					IsDef[Bi] = true
					local Pl = Pos[Ld]
					local Word = (Bi - 1) * Exit + cbit32rshift(Pl, 5) + 1
					DefOut[Word] = cbit32lshift(1, cbit32band(Pl, 31))
				end
			end
			do
				local Pe = Pos[Ed]
				local Word = (EntryBlock.webIdx - 1) * Exit + cbit32rshift(Pe, 5) + 1
				Inn[Word] = cbit32lshift(1, cbit32band(Pe, 31))
			end
			local Changed = true
			while Changed do
				Changed = false
				for Bi = 1, Nbl do
					local Base = (Bi - 1) * Exit
					local Preds = Blocks[Bi].preds
					for Tail = 1, #Preds do
						local Pi = Preds[Tail].webIdx
						if Pi then
							local Pbase = (Pi - 1) * Exit
							local SrcArr = IsDef[Pi] and DefOut or Inn
							for Word = 1, Exit do
								local Value = SrcArr[Pbase + Word]
								if Value ~= 0 then
									local Cur = Inn[Base + Word]
									local Nv = cbit32bor(Cur, Value)
									if Nv ~= Cur then
										Inn[Base + Word] = Nv
										Changed = true
									end
								end
							end
						end
					end
				end
			end
			local FirstOf = {}
			for Ri = 1, #Recs, 2 do
				local Bi = Recs[Ri].webIdx
				local First2 = FirstOf[Bi]
				if First2 == nil then
					First2 = false
					local Base = (Bi - 1) * Exit
					for Word = 1, Exit do
						local Word2 = Inn[Base + Word]
						local Bitpos = 0
						while Word2 ~= 0 do
							if cbit32band(Word2, 1) == 1 then
								local Data = Ids[(Word - 1) * 32 + Bitpos + 1]
								if First2 then
									Union(First2, Data)
								else
									First2 = Data
								end
							end
							Word2 = cbit32rshift(Word2, 1)
							Bitpos = Bitpos + 1
						end
					end
					FirstOf[Bi] = First2
				end
				Recs[Ri + 1].var = First2 or nil
			end
		end
	end

	local FullW, PartW = {}, {}
	for _, Cap in cipairs(RefCaps) do
		local Reg = Cap.reg
		local Exit = Cap.node.var
		if Exit then
			local Fw = FullW[Reg]
			if not Fw then
				Fw = {}
				FullW[Reg] = Fw
			end
			local Pw = PartW[Reg]
			if not Pw then
				Pw = {}
				PartW[Reg] = Pw
			end
			local Visited = {}
			local StopAt
			local function ScanBlock(Block, From)
				for Idx = From, #Block.stmts do
					local Str = Block.stmts[Idx]
					if Str.k == "close" and Str.a <= Reg then
						StopAt = Idx
						return false
					end
					if Str.k == "def" and Str.dst == Reg then
						Union(Exit, Str.did)
					elseif Str.k == "mdef" then
						for Tail, Rr in cipairs(Str.dsts) do
							if Rr == Reg then
								Union(Exit, Str.dids[Tail])
							end
						end
					elseif Str.k == "ncdef" then
						if Str.fnReg == Reg then
							Union(Exit, Str.didF)
						end
						if Str.selfReg == Reg then
							Union(Exit, Str.didS)
						end
					end
				end
				local Tag = Block.term
				if Tag.k == "if" then
					local Item = Tag.c
					if (Item.t == "FNPrep" or Item.t == "FNLoop") and Item.base + 2 == Reg then
						Union(Exit, Item.did)
					end
					if Item.t == "FGLoop" then
						for Tail = 1, Item.nv do
							if Item.base + 2 + Tail == Reg then
								Union(Exit, Item.dids[Tail])
							end
						end
					end
				end
				StopAt = math.huge
				return true
			end
			local Stack = {}
			local Cb, From = Cap.block, Cap.idx
			local Prev = Pw[Cb]
			local Covered = Prev and From >= Prev[1] and From <= Prev[2] and Find(Prev[3]) == Find(Exit)
			if not Covered then
				if ScanBlock(Cb, From) then
					for _, Str in cipairs(Cb.succs) do
						if not Visited[Str] then
							Visited[Str] = true
							Stack[#Stack + 1] = Str
						end
					end
				end
				Pw[Cb] = { From, StopAt, Exit }
			end
			while #Stack > 0 do
				local Block = ctableremove(Stack)
				local Fwv = Fw[Block]
				if not (Fwv and Find(Fwv) == Find(Exit)) then
					Fw[Block] = Exit
					if ScanBlock(Block, 1) then
						for _, Str in cipairs(Block.succs) do
							if not Visited[Str] then
								Visited[Str] = true
								Stack[#Stack + 1] = Str
							end
						end
					end
				end
			end
		end
	end

	local Vars = {}
	local VarList = {}
	local NVars = 0
	local function VarOf(Did)
		local Root = Find(Did)
		local Value = Vars[Root]
		if not Value then
			NVars = NVars + 1
			Value = { id = NVars, reg = Defs[Root].reg, nuse = 0, defList = {} }
			Vars[Root] = Value
			VarList[NVars] = Value
		end
		return Value
	end
	for Id = 1, #Defs do
		local Data = Defs[Id]
		local Root = Find(Id)
		local Value = Vars[Root]
		if Value then
			local Dl = Value.defList
			Dl[#Dl + 1] = Data
		else
			NVars = NVars + 1
			Value = { id = NVars, reg = Defs[Root].reg, nuse = 0, defList = { Data } }
			Vars[Root] = Value
			VarList[NVars] = Value
		end
		if Data.param then
			Value.isParam = true
		end
		if Data.loopvar then
			Value.isLoopVar = true
		end
		if Data.entry and not Data.param then
			Value.entryUndef = true
		end
	end
	local function AnnotateExpr(Expr)
		if Expr.t == "R" then
			local Data = Expr.var
			if Data then
				local Value = VarOf(Data)
				Expr.var = Value
				Value.nuse = Value.nuse + 1
				if Expr.refcap then
					Value.refCaptured = true
				end
				if Expr.noinline then
					Value.captured = true
				end
			end
			return
		end
		ForEachChild2(Expr, AnnotateExpr)
	end
	for _, Block in cipairs(Blocks) do
		for _, Str in cipairs(Block.stmts) do
			ForEachStmtExpr(Str, AnnotateExpr)
			if Str.k == "def" then
				Str.dvar = VarOf(Str.did)
				Str.dvar.defStmt = Str.dvar.defStmt or Str
			elseif Str.k == "mdef" then
				Str.dvars = {}
				for Tail = 1, #Str.dsts do
					Str.dvars[Tail] = VarOf(Str.dids[Tail])
					Str.dvars[Tail].defStmt = Str
				end
			elseif Str.k == "ncdef" then
				Str.fvar = VarOf(Str.didF)
				Str.svar = VarOf(Str.didS)
			end
		end
		local Tag = Block.term
		ForEachTermExpr(Tag, AnnotateExpr)
		if Tag.k == "if" then
			local Item = Tag.c
			if Item.t == "FNLoop" and Item.idxNode then
				AnnotateExpr(Item.idxNode)
			end
			if Item.t == "FNPrep" or Item.t == "FNLoop" then
				Item.var = VarOf(Item.did)
			elseif Item.t == "FGLoop" then
				Item.vars = {}
				for Tail = 1, Item.nv do
					Item.vars[Tail] = VarOf(Item.dids[Tail])
				end
			end
		end
	end
	local ParamVars = {}
	for Reg = 0, Nparams - 1 do
		ParamVars[Reg + 1] = VarOf(EntryDef[Reg])
	end

	return { vars = VarList, paramVars = ParamVars, find = Find }
end

return {
	BuildWebs = BuildWebs,
}
end)()

modules["Structurer"] = (function()
local Ir = modules["Ir"]
local Liveness = modules["Liveness"]

local Cur = Ir.Cur
local ExprEffect = Ir.ExprEffect
local Knum = Ir.Knum
local Neg = Ir.Neg
local IsMarker = Liveness.IsMarker

local function AnalyzeCFG(Cfg)
	local Entry = Cfg.entry
	local Post, Visited = {}, {}
	do
		local Stack = { { Entry, 1 } }
		Visited[Entry] = true
		while #Stack > 0 do
			local Top = Stack[#Stack]
			local Block, Index = Top[1], Top[2]
			local Ss = Block.succs
			if Index <= #Ss then
				Top[2] = Index + 1
				local Str = Ss[Index]
				if not Visited[Str] then
					Visited[Str] = true
					Stack[#Stack + 1] = { Str, 1 }
				end
			else
				Post[#Post + 1] = Block
				Stack[#Stack] = nil
			end
		end
	end
	local Count = #Post
	local RpoList = {}
	local Rpo = {}
	for Index = 1, Count do
		RpoList[Index] = Post[Count - Index + 1]
		Rpo[RpoList[Index]] = Index
	end
	local Idom = { [Entry] = Entry }
	local function Intersect(First, Block)
		while First ~= Block do
			while Rpo[First] > Rpo[Block] do
				First = Idom[First]
			end
			while Rpo[Block] > Rpo[First] do
				Block = Idom[Block]
			end
		end
		return First
	end
	local Changed = true
	while Changed do
		Changed = false
		for Index = 2, Count do
			local Block = RpoList[Index]
			local New
			for _, Pos in cipairs(Block.preds) do
				if Idom[Pos] then
					if New then
						New = Intersect(Pos, New)
					else
						New = Pos
					end
				end
			end
			if New and Idom[Block] ~= New then
				Idom[Block] = New
				Changed = true
			end
		end
	end
	local Children = {}
	for _, Block in cipairs(RpoList) do
		Children[Block] = {}
	end
	for Index = 2, Count do
		local Block = RpoList[Index]
		local Pos = Idom[Block]
		Children[Pos][#Children[Pos] + 1] = Block
	end
	local Tin, Tout, Clock = {}, {}, 0
	do
		local Stack = { { Entry, 1 } }
		Clock = Clock + 1
		Tin[Entry] = Clock
		while #Stack > 0 do
			local Top = Stack[#Stack]
			local Block, Index = Top[1], Top[2]
			local Ch = Children[Block]
			if Index <= #Ch then
				Top[2] = Index + 1
				local Item = Ch[Index]
				Clock = Clock + 1
				Tin[Item] = Clock
				Stack[#Stack + 1] = { Item, 1 }
			else
				Clock = Clock + 1
				Tout[Block] = Clock
				Stack[#Stack] = nil
			end
		end
	end
	local function Dominates(First, Block)
		return Tin[First] <= Tin[Block] and Tout[Block] <= Tout[First]
	end

	local IsBack = {}
	local IsHeader = {}
	local Latches = {}
	for _, Block in cipairs(RpoList) do
		for _, Str in cipairs(Block.succs) do
			if Dominates(Str, Block) then
				IsBack[Block] = IsBack[Block] or {}
				IsBack[Block][Str] = true
				IsHeader[Str] = true
				Latches[Str] = Latches[Str] or {}
				Latches[Str][#Latches[Str] + 1] = Block
			end
		end
	end
	local LoopSet = {}
	for Hash, Ls in cpairs(Latches) do
		local Set = { [Hash] = true }
		local Stack = {}
		for _, Local in cipairs(Ls) do
			if not Set[Local] then
				Set[Local] = true
				Stack[#Stack + 1] = Local
			end
		end
		while #Stack > 0 do
			local Block = ctableremove(Stack)
			for _, Pos in cipairs(Block.preds) do
				if not Set[Pos] and Visited[Pos] then
					Set[Pos] = true
					Stack[#Stack + 1] = Pos
				end
			end
		end
		LoopSet[Hash] = Set
	end
	local function LoopSize(Hash)
		local Item = 0
		for _ in cpairs(LoopSet[Hash]) do
			Item = Item + 1
		end
		return Item
	end

	local FwdIn = {}
	for _, Block in cipairs(RpoList) do
		FwdIn[Block] = 0
	end
	for _, Block in cipairs(RpoList) do
		for _, Str in cipairs(Block.succs) do
			if not (IsBack[Block] and IsBack[Block][Str]) then
				FwdIn[Str] = FwdIn[Str] + 1
			end
		end
	end

	local Hoisted = {}
	local Parent = {}
	for _, Block in cipairs(RpoList) do
		if Block ~= Entry then
			Parent[Block] = Idom[Block]
		end
	end
	local Headers = {}
	for Hash in cpairs(LoopSet) do
		Headers[#Headers + 1] = Hash
	end
	ctablesort(Headers, function(First, Block)
		local Sa, Sb = LoopSize(First), LoopSize(Block)
		if Sa ~= Sb then
			return Sa < Sb
		end
		return Rpo[First] < Rpo[Block]
	end)
	for _, Hash in cipairs(Headers) do
		local L = LoopSet[Hash]
		for _, Block in cipairs(RpoList) do
			if Block ~= Entry and not L[Block] and Parent[Block] and L[Parent[Block]] and Dominates(Hash, Block) then
				Parent[Block] = Hash
				Hoisted[Block] = true
			end
		end
	end
	local Kids = {}
	for _, Block in cipairs(RpoList) do
		Kids[Block] = {}
	end
	for _, Block in cipairs(RpoList) do
		if Block ~= Entry then
			local Pos = Parent[Block]
			Kids[Pos][#Kids[Pos] + 1] = Block
		end
	end
	for _, Block in cipairs(RpoList) do
		ctablesort(Kids[Block], function(First, Item)
			return Rpo[First] < Rpo[Item]
		end)
	end

	return {
		rpo = Rpo,
		rpoList = RpoList,
		idom = Idom,
		kids = Kids,
		parent = Parent,
		isBack = IsBack,
		isHeader = IsHeader,
		loopSet = LoopSet,
		fwdIn = FwdIn,
		hoisted = Hoisted,
		dominates = Dominates,
	}
end

local function BuildTree(Cfg, Info)
	local LabelN = 0
	local function NewLabel()
		LabelN = LabelN + 1
		return LabelN
	end
	local BlockLabel = {}
	local LoopLabel = {}
	local Emitted = {}
	local DoTree, NodeWithin, DoBranch

	local function IsMerge(Peer)
		return Info.fwdIn[Peer] >= 2 or Info.hoisted[Peer] == true
	end

	local function MergeKids(X, Outside)
		local Out = {}
		local L = Info.isHeader[X] and Info.loopSet[X] or nil
		for _, Peer in cipairs(Info.kids[X]) do
			if IsMerge(Peer) then
				local InLoop = L and L[Peer] or false
				if (Outside and L and not InLoop) or (not Outside and (not L or InLoop)) then
					Out[#Out + 1] = Peer
				end
			end
		end
		ctablesort(Out, function(First, Block)
			return Info.rpo[First] > Info.rpo[Block]
		end)
		return Out
	end

	local function StmtNodes(Block)
		local Out = {}
		for _, Str in cipairs(Block.stmts) do
			Out[#Out + 1] = { n = "Stmt", s = Str }
		end
		return Out
	end

	function DoBranch(Src, Tgt)
		if Info.isBack[Src] and Info.isBack[Src][Tgt] then
			return { { n = "Br", label = LoopLabel[Tgt], kind = "cont" } }
		end
		if BlockLabel[Tgt] then
			return { { n = "Br", label = BlockLabel[Tgt], kind = "exit" } }
		end
		if IsMerge(Tgt) then
			error("structuring: branch to merge node without enclosing block (irreducible control flow?)")
		end
		return DoTree(Tgt)
	end

	function NodeWithin(X, Ys, Idx)
		if Idx > #Ys then
			if Emitted[X] then
				error("structuring: block emitted twice")
			end
			Emitted[X] = true
			local Seq = StmtNodes(X)
			local Tag = X.term
			if Tag.k == "goto" then
				local Br = DoBranch(X, Tag.to)
				for _, Node in cipairs(Br) do
					Seq[#Seq + 1] = Node
				end
			elseif Tag.k == "if" then
				Seq[#Seq + 1] =
					{ n = "If", c = Tag.c, a = DoBranch(X, Tag.t), b = DoBranch(X, Tag.f), term = Tag, blk = X }
			elseif Tag.k == "ret" then
				Seq[#Seq + 1] = { n = "Ret", vals = Tag.vals }
			end
			return Seq
		end
		local Peer = Ys[Idx]
		local Lab = NewLabel()
		BlockLabel[Peer] = Lab
		local Inner = NodeWithin(X, Ys, Idx + 1)
		BlockLabel[Peer] = nil
		local Out = { { n = "Block", label = Lab, body = Inner } }
		local After = DoTree(Peer)
		for _, Node in cipairs(After) do
			Out[#Out + 1] = Node
		end
		return Out
	end

	function DoTree(X)
		if Info.isHeader[X] then
			local Outs = MergeKids(X, true)
			local Ins = MergeKids(X, false)
			local function Wrap(Index, InnerLabel)
				if Index > #Outs then
					local Lab = NewLabel()
					LoopLabel[X] = Lab
					local Body = NodeWithin(X, Ins, 1)
					LoopLabel[X] = nil
					return { { n = "Loop", label = Lab, body = Body, header = X, exitLabel = InnerLabel } }
				end
				local Peer = Outs[Index]
				local Lab = NewLabel()
				BlockLabel[Peer] = Lab
				local Inner = Wrap(Index + 1, Lab)
				BlockLabel[Peer] = nil
				local Out = { { n = "Block", label = Lab, body = Inner, exitOf = true } }
				local After = DoTree(Peer)
				for _, Node in cipairs(After) do
					Out[#Out + 1] = Node
				end
				return Out
			end
			return Wrap(1, nil)
		end
		return NodeWithin(X, MergeKids(X, false), 1)
	end

	local Tree = DoTree(Cfg.entry)
	return Tree
end

local Loopkinds = { While = true, Repeat = true, LoopT = true, ForN = true, ForG = true }

local function IsLoopish(Count)
	return Loopkinds[Count] or Count == "DoBlock"
end

local function BrTo(Seq, Label)
	return #Seq == 1 and Seq[1].n == "Br" and Seq[1].label == Label
end

local function IsExitNode(Node)
	local Count = Node.n
	return Count == "Br" or Count == "Ret" or Count == "Break" or Count == "Continue"
end

local function SeqExits(Seq)
	local Last = Seq[#Seq]
	if not Last then
		return false
	end
	if IsExitNode(Last) then
		return true
	end
	if Last.n == "If" then
		return SeqExits(Last.a) and #Last.b > 0 and SeqExits(Last.b)
	end
	return false
end

local ChildSeqs
local NoSeqs = {}

function ChildSeqs(Node)
	local Count = Node.n
	if Count == "If" then
		return { Node.a, Node.b }
	elseif Count == "Block" or Count == "Loop" or Count == "DoBlock" or Loopkinds[Count] then
		return { Node.body }
	end
	return NoSeqs
end

local function CountBr(Seq, Label)
	local Item = 0
	for Index = 1, #Seq do
		local Node = Seq[Index]
		local Count = Node.n
		if Count == "Br" then
			if Node.label == Label then
				Item = Item + 1
			end
		elseif Count == "If" then
			local First = Node.a
			if First then
				Item = Item + CountBr(First, Label)
				local Block = Node.b
				if Block then
					Item = Item + CountBr(Block, Label)
				end
			end
		elseif Count == "Block" or Count == "Loop" or Count == "DoBlock" or Loopkinds[Count] then
			Item = Item + CountBr(Node.body, Label)
		end
	end
	return Item
end

local function TreeSize(Seq)
	local Item = 0
	for Index = 1, #Seq do
		local Node = Seq[Index]
		local Count = Node.n
		Item = Item + 1
		if Count == "If" then
			local First = Node.a
			if First then
				Item = Item + TreeSize(First)
				local Block = Node.b
				if Block then
					Item = Item + TreeSize(Block)
				end
			end
		elseif Count == "Block" or Count == "Loop" or Count == "DoBlock" or Loopkinds[Count] then
			Item = Item + TreeSize(Node.body)
		end
	end
	return Item
end

local function StripTail(Seq, Label)
	local Count = #Seq
	if Count == 0 then
		return Seq
	end
	local Last = Seq[Count]
	if (Label ~= nil and Last.n == "Br" and Last.label == Label) or (Label == nil and Last.n == "Continue") then
		Seq[Count] = nil
		return StripTail(Seq, Label)
	elseif Last.n == "If" then
		Last.a = StripTail(Last.a, Label)
		Last.b = StripTail(Last.b, Label)
	elseif Last.n == "Block" or Last.n == "DoBlock" then
		Last.body = StripTail(Last.body, Label)
	end
	return Seq
end

local function BuildForGExplist(Ops, Out)
	local Explist = {}
	local Pos = 1
	while Pos <= 3 do
		local Op = Ops[Pos]
		local Mark = (Op.t == "R" and Op.var and Op.var.defStmt and Op.var.defStmt.k == "mdef") and Op.var.defStmt
			or nil
		if Mark and Mark.dvars[1] == Op.var and (Pos + #Mark.dvars - 1 == 3) then
			local Okk = true
			for Tail = 1, #Mark.dvars do
				local Object = Ops[Pos + Tail - 1]
				if not (Object.t == "R" and Object.var == Mark.dvars[Tail]) then
					Okk = false
				end
			end
			local Found
			if Okk then
				for Idx = #Out, 1, -1 do
					if Out[Idx].n == "Stmt" and Out[Idx].s == Mark then
						Found = Idx
						break
					end
				end
			end
			if Found then
				ctableremove(Out, Found)
				Mark.e.multi = true
				Explist[#Explist + 1] = Mark.e
				return Explist
			end
		end
		Explist[#Explist + 1] = Op
		Pos = Pos + 1
	end
	while #Explist > 1 and Explist[#Explist].t == "K" and Explist[#Explist].kind == "nil" do
		Explist[#Explist] = nil
	end
	return Explist
end

local function TailMarkerIf(Seq)
	local Last = Seq[#Seq]
	if not Last or Last.n ~= "If" then
		return false
	end
	if IsMarker(Last.c) then
		return Last.c.t == "FNLoop" or Last.c.t == "FGLoop"
	end
	if #Last.b > 0 and #Last.a > 0 then
		return TailMarkerIf(Last.a) or TailMarkerIf(Last.b)
	end
	return false
end

local function FlattenTailGuards(Seq)
	while true do
		local Last = Seq[#Seq]
		if not (Last and Last.n == "If" and #Last.b > 0 and #Last.a > 0) or IsMarker(Last.c) then
			return Seq
		end
		local AExits, BExits = SeqExits(Last.a), SeqExits(Last.b)
		local HoistA
		if AExits and BExits then
			HoistA = TailMarkerIf(Last.a)
		elseif AExits then
			HoistA = false
		elseif BExits then
			HoistA = true
		else
			return Seq
		end
		if HoistA then
			local Rest = Last.a
			Last.a = Last.b
			Last.b = {}
			Last.c = Neg(Last.c)
			for _, Reg in cipairs(Rest) do
				Seq[#Seq + 1] = Reg
			end
		else
			local Rest = Last.b
			Last.b = {}
			for _, Reg in cipairs(Rest) do
				Seq[#Seq + 1] = Reg
			end
		end
	end
end

local function ContainsLoop(Seq)
	for _, Node in cipairs(Seq) do
		if Node.n == "Loop" then
			return true
		end
		for _, Cs in cipairs(ChildSeqs(Node)) do
			if ContainsLoop(Cs) then
				return true
			end
		end
	end
	return false
end

local RecognizeSeq

local function FindFirstLoop(Seq)
	local First = Seq[1]
	if not First then
		return nil
	end
	if First.n == "Loop" then
		return Seq, 1
	end
	if First.n == "Block" then
		return FindFirstLoop(First.body)
	end
	return nil
end

local function ConvertLoop(L)
	local Body = L.body
	local NextByte = #Body
	local Last = Body[NextByte]
	if Last and Last.n == "If" then
		local Item = Last.c
		if Item.t == "FNLoop" or Item.t == "FGLoop" then
			return nil
		end
		local function IsExitArm(Arm)
			return #Arm == 1 and Arm[1].n == "Br" and not (Arm[1].kind == "cont" and Arm[1].label == L.label)
		end
		if NextByte == 1 then
			if IsExitArm(Last.b) then
				local Node = Last.b[1]
				return {
					{
						n = "While",
						c = Item,
						body = Last.a,
						label = L.label,
						exitLabel = Node.label,
						exitKind = Node.kind,
					},
					{ n = "Br", label = Node.label, kind = Node.kind },
				}
			elseif IsExitArm(Last.a) then
				local Node = Last.a[1]
				return {
					{
						n = "While",
						c = Neg(Item),
						body = Last.b,
						label = L.label,
						exitLabel = Node.label,
						exitKind = Node.kind,
					},
					{ n = "Br", label = Node.label, kind = Node.kind },
				}
			end
		end
		if NextByte >= 2 then
			local First, Block = Last.a, Last.b
			if #First == 1 and #Block == 1 and First[1].n == "Br" and Block[1].n == "Br" then
				if
					Block[1].kind == "cont"
					and Block[1].label == L.label
					and not (First[1].kind == "cont" and First[1].label == L.label)
				then
					Body[NextByte] = nil
					return {
						{
							n = "Repeat",
							c = Item,
							body = Body,
							label = L.label,
							exitLabel = First[1].label,
							exitKind = First[1].kind,
						},
						{ n = "Br", label = First[1].label, kind = First[1].kind },
					}
				elseif
					First[1].kind == "cont"
					and First[1].label == L.label
					and not (Block[1].kind == "cont" and Block[1].label == L.label)
				then
					Body[NextByte] = nil
					return {
						{
							n = "Repeat",
							c = Neg(Item),
							body = Body,
							label = L.label,
							exitLabel = Block[1].label,
							exitKind = Block[1].kind,
						},
						{ n = "Br", label = Block[1].label, kind = Block[1].kind },
					}
				end
			end
		end
	end
	return { { n = "LoopT", body = Body, label = L.label, exitLabel = L.exitLabel, exitKind = "exit" } }
end

function RecognizeSeq(Seq)
	local Out = {}
	for Index = 1, #Seq do
		local Node = Seq[Index]
		local Count = Node.n
		if Count == "If" then
			Node.a = RecognizeSeq(Node.a)
			Node.b = RecognizeSeq(Node.b)
			if Node.c.t == "FNPrep" then
				local First, Block = Node.a, Node.b
				local Done = false
				if #Block == 1 and Block[1].n == "Br" then
					local RegE, Ek = Block[1].label, Block[1].kind
					local Cont, Idx = FindFirstLoop(First)
					if Cont then
						local L = Cont[Idx]
						local Lb = FlattenTailGuards(L.body)
						L.body = Lb
						local LastN = Lb[#Lb]
						if
							LastN
							and LastN.n == "If"
							and LastN.c.t == "FNLoop"
							and BrTo(LastN.a, L.label)
							and #LastN.b == 1
							and LastN.b[1].n == "Br"
							and LastN.b[1].label == RegE
							and LastN.b[1].kind == Ek
						then
							Lb[#Lb] = nil
							Cont[Idx] = {
								n = "ForN",
								prep = Node.c,
								body = Lb,
								label = L.label,
								exitLabel = RegE,
								exitKind = Ek,
							}
							ctableinsert(Cont, Idx + 1, { n = "Br", label = RegE, kind = Ek })
							for _, X in cipairs(First) do
								Out[#Out + 1] = X
							end
							Done = true
						end
					end
					if not Done then
						if not ContainsLoop(First) then
							Out[#Out + 1] =
								{ n = "ForN", prep = Node.c, body = First, label = -1, exitLabel = RegE, exitKind = Ek }
							Out[#Out + 1] = { n = "Br", label = RegE, kind = Ek }
							Done = true
						end
					end
				end
				if not Done and not ContainsLoop(First) then
					Out[#Out + 1] = { n = "ForN", prep = Node.c, body = First, label = -1 }
					for _, X in cipairs(Block) do
						Out[#Out + 1] = X
					end
					Done = true
				end
				if not Done then
					Out[#Out + 1] = { n = "Unsup", text = "unrecognised numeric for-loop shape" }
				end
			elseif
				Node.c.t == "FGLoop"
				and Out[#Out]
				and Out[#Out].n == "Stmt"
				and Out[#Out].s.k == "fgprep"
				and not ContainsLoop(Node.a)
			then
				local Prev = Out[#Out]
				Out[#Out] = nil
				local Explist = BuildForGExplist(Prev.s.ops, Out)
				Out[#Out + 1] = { n = "ForG", c = Node.c, explist = Explist, body = Node.a, label = -1 }
				for _, X in cipairs(Node.b) do
					Out[#Out + 1] = X
				end
			else
				Out[#Out + 1] = Node
			end
		elseif Count == "Block" then
			Node.body = RecognizeSeq(Node.body)
			local Prev = Out[#Out]
			if Prev and Prev.n == "Stmt" and Prev.s.k == "fgprep" then
				local Cont, Idx = FindFirstLoop({ Node })
				if Cont then
					local L = Cont[Idx]
					if #L.body == 1 and L.body[1].n == "If" and L.body[1].c.t == "FGLoop" then
						local Ifn = L.body[1]
						if #Ifn.b == 1 and Ifn.b[1].n == "Br" then
							local RegE, Ek = Ifn.b[1].label, Ifn.b[1].kind
							Out[#Out] = nil
							local Explist = BuildForGExplist(Prev.s.ops, Out)
							Cont[Idx] = {
								n = "ForG",
								c = Ifn.c,
								explist = Explist,
								body = Ifn.a,
								label = L.label,
								exitLabel = RegE,
								exitKind = Ek,
							}
							ctableinsert(Cont, Idx + 1, { n = "Br", label = RegE, kind = Ek })
						end
					end
				end
			end
			Out[#Out + 1] = Node
		elseif Count == "Loop" then
			Node.body = RecognizeSeq(Node.body)
			if TailMarkerIf(Node.body) then
				Node.body = FlattenTailGuards(Node.body)
			end
			local Prev = Out[#Out]
			local Ifn = (#Node.body == 1 and Node.body[1].n == "If" and Node.body[1].c.t == "FGLoop") and Node.body[1]
				or nil
			if Prev and Prev.n == "Stmt" and Prev.s.k == "fgprep" and Ifn and #Ifn.b == 1 and Ifn.b[1].n == "Br" then
				local RegE, Ek = Ifn.b[1].label, Ifn.b[1].kind
				Out[#Out] = nil
				local Explist = BuildForGExplist(Prev.s.ops, Out)
				Out[#Out + 1] = {
					n = "ForG",
					c = Ifn.c,
					explist = Explist,
					body = Ifn.a,
					label = Node.label,
					exitLabel = RegE,
					exitKind = Ek,
				}
				Out[#Out + 1] = { n = "Br", label = RegE, kind = Ek }
			else
				local Rep = ConvertLoop(Node)
				if Rep then
					for _, X in cipairs(Rep) do
						Out[#Out + 1] = X
					end
				else
					Out[#Out + 1] = Node
				end
			end
		else
			Out[#Out + 1] = Node
		end
	end
	return Out
end

local function FinalizeLoops(Seq)
	for Index = 1, #Seq do
		local Node = Seq[Index]
		if Node.n == "If" and IsMarker(Node.c) then
			Seq[Index] = { n = "Unsup", text = "unrecognised loop shape" }
			Node = Seq[Index]
		end
		if Node.n == "Loop" then
			Seq[Index] = { n = "LoopT", body = Node.body, label = Node.label, exitLabel = Node.exitLabel }
			Node = Seq[Index]
		end
		for _, Cs in cipairs(ChildSeqs(Node)) do
			FinalizeLoops(Cs)
		end
	end
end

local function LowerBr(Seq, Ctx)
	for Index = 1, #Seq do
		local Node = Seq[Index]
		local Count = Node.n
		if Count == "Br" then
			if Ctx then
				if Node.kind == "cont" and Node.label == Ctx.label then
					Seq[Index] = { n = "Continue" }
				elseif Node.kind == (Ctx.exitKind or "exit") and Node.label == Ctx.exitLabel then
					Seq[Index] = { n = "Break" }
				end
			end
		elseif Loopkinds[Count] then
			LowerBr(Node.body, { label = Node.label, exitLabel = Node.exitLabel, exitKind = Node.exitKind })
		elseif Count == "DoBlock" then
			LowerBr(Node.body, nil)
		else
			for _, Cs in cipairs(ChildSeqs(Node)) do
				LowerBr(Cs, Ctx)
			end
		end
	end
end

local function ReplaceBrWithContinue(Seq, Label)
	local Ok = true
	for Index = 1, #Seq do
		local Node = Seq[Index]
		if Node.n == "Br" and Node.label == Label then
			Seq[Index] = { n = "Continue" }
		elseif IsLoopish(Node.n) then
			if CountBr(Node.body, Label) > 0 then
				Ok = false
			end
		else
			for _, Cs in cipairs(ChildSeqs(Node)) do
				if not ReplaceBrWithContinue(Cs, Label) then
					Ok = false
				end
			end
		end
	end
	return Ok
end

local function LastIsBr(Seq, Label)
	local Local = Seq[#Seq]
	return Local ~= nil and Local.n == "Br" and Local.label == Label
end

local Normalize

function Normalize(Seq)
	local Out, Object = nil, 0
	for Idx = 1, #Seq do
		local Node = Seq[Idx]
		local Count = Node.n
		if Count == "If" then
			Node.a = Normalize(Node.a)
			Node.b = Normalize(Node.b)
			if #Node.a == 0 and #Node.b > 0 then
				Node.c = Neg(Node.c)
				Node.a, Node.b = Node.b, Node.a
			end
			if #Node.a == 0 and #Node.b == 0 then
				local Rd, Wr = ExprEffect(Node.c)
				if not IsMarker(Node.c) and (Rd or Wr) then
					local Ns
					if Node.c.t == "Call" or Node.c.t == "MCall" then
						Ns = { n = "Stmt", s = { k = "call", e = Node.c } }
					else
						Ns = { n = "Stmt", s = { k = "eval", e = Node.c } }
					end
					if Out then
						Object = Object + 1
						Out[Object] = Ns
					elseif Seq[Object + 1] == Ns then
						Object = Object + 1
					else
						Out = ctablemove(Seq, 1, Object, 1, {})
						Object = Object + 1
						Out[Object] = Ns
					end
				end
			elseif #Node.b > 0 and SeqExits(Node.a) and not SeqExits(Node.b) then
				local Rest = Node.b
				Node.b = {}
				if Out then
					Object = Object + 1
					Out[Object] = Node
				elseif Seq[Object + 1] == Node then
					Object = Object + 1
				else
					Out = ctablemove(Seq, 1, Object, 1, {})
					Object = Object + 1
					Out[Object] = Node
				end
				for Tail = 1, #Rest do
					local Reg = Rest[Tail]
					if Out then
						Object = Object + 1
						Out[Object] = Reg
					elseif Seq[Object + 1] == Reg then
						Object = Object + 1
					else
						Out = ctablemove(Seq, 1, Object, 1, {})
						Object = Object + 1
						Out[Object] = Reg
					end
				end
			elseif #Node.b > 0 and SeqExits(Node.b) and not SeqExits(Node.a) then
				local Rest = Node.a
				Node.a = Node.b
				Node.b = {}
				Node.c = Neg(Node.c)
				if Out then
					Object = Object + 1
					Out[Object] = Node
				elseif Seq[Object + 1] == Node then
					Object = Object + 1
				else
					Out = ctablemove(Seq, 1, Object, 1, {})
					Object = Object + 1
					Out[Object] = Node
				end
				for Tail = 1, #Rest do
					local Reg = Rest[Tail]
					if Out then
						Object = Object + 1
						Out[Object] = Reg
					elseif Seq[Object + 1] == Reg then
						Object = Object + 1
					else
						Out = ctablemove(Seq, 1, Object, 1, {})
						Object = Object + 1
						Out[Object] = Reg
					end
				end
			else
				if Out then
					Object = Object + 1
					Out[Object] = Node
				elseif Seq[Object + 1] == Node then
					Object = Object + 1
				else
					Out = ctablemove(Seq, 1, Object, 1, {})
					Object = Object + 1
					Out[Object] = Node
				end
			end
		elseif Count == "Block" then
			Node.body = Normalize(Node.body)
			local L = Node.label
			local Body = Node.body
			local Key = 1
			while Key < #Body do
				local X = Body[Key]
				if X.n == "If" and #X.b == 0 and LastIsBr(X.a, L) then
					local Rest = {}
					for Tail = Key + 1, #Body do
						Rest[#Rest + 1] = Body[Tail]
						Body[Tail] = nil
					end
					X.b = Normalize(Rest)
					X.a = StripTail(X.a, L)
					break
				end
				Key = Key + 1
			end
			Node.body = StripTail(Node.body, L)
			if CountBr(Node.body, L) == 0 then
				local NextByte = Node.body
				for Tail = 1, #NextByte do
					local Reg = NextByte[Tail]
					if Out then
						Object = Object + 1
						Out[Object] = Reg
					elseif Seq[Object + 1] == Reg then
						Object = Object + 1
					else
						Out = ctablemove(Seq, 1, Object, 1, {})
						Object = Object + 1
						Out[Object] = Reg
					end
				end
			else
				if Out then
					Object = Object + 1
					Out[Object] = Node
				elseif Seq[Object + 1] == Node then
					Object = Object + 1
				else
					Out = ctablemove(Seq, 1, Object, 1, {})
					Object = Object + 1
					Out[Object] = Node
				end
			end
		elseif
			Count == "DoBlock"
			and (function()
				local function HasBreak(Str)
					for _, X in cipairs(Str) do
						if X.n == "Break" then
							return true
						end
						if not IsLoopish(X.n) then
							for _, Cs in cipairs(ChildSeqs(X)) do
								if HasBreak(Cs) then
									return true
								end
							end
						end
					end
					return false
				end
				Node.body = Normalize(Node.body)
				return not HasBreak(Node.body)
			end)()
		then
			local NextByte = Node.body
			for Tail = 1, #NextByte do
				local Reg = NextByte[Tail]
				if Out then
					Object = Object + 1
					Out[Object] = Reg
				elseif Seq[Object + 1] == Reg then
					Object = Object + 1
				else
					Out = ctablemove(Seq, 1, Object, 1, {})
					Object = Object + 1
					Out[Object] = Reg
				end
			end
		elseif Loopkinds[Count] or Count == "DoBlock" then
			Node.body = Normalize(Node.body)
			if Loopkinds[Count] then
				Node.body = StripTail(Node.body, Node.label)
				Node.body = StripTail(Node.body, nil)
				local Last = Node.body[#Node.body]
				if Last and Last.n == "Block" then
					local RegB = Last
					if CountBr(RegB.body, RegB.label) > 0 then
						local Clone = RegB.body
						if ReplaceBrWithContinue(Clone, RegB.label) then
							Node.body[#Node.body] = nil
							for _, Reg in cipairs(Clone) do
								Node.body[#Node.body + 1] = Reg
							end
						end
					end
				end
			end
			if Out then
				Object = Object + 1
				Out[Object] = Node
			elseif Seq[Object + 1] == Node then
				Object = Object + 1
			else
				Out = ctablemove(Seq, 1, Object, 1, {})
				Object = Object + 1
				Out[Object] = Node
			end
		else
			if Out then
				Object = Object + 1
				Out[Object] = Node
			elseif Seq[Object + 1] == Node then
				Object = Object + 1
			else
				Out = ctablemove(Seq, 1, Object, 1, {})
				Object = Object + 1
				Out[Object] = Node
			end
		end
		local LastNd
		if Out then
			LastNd = Out[Object]
		else
			LastNd = Seq[Object]
		end
		if LastNd and IsExitNode(LastNd) then
			break
		end
	end
	if Out then
		return Out
	end
	if Object == #Seq then
		return Seq
	end
	return ctablemove(Seq, 1, Object, 1, {})
end

local function NormalizeFix(Tag)
	local Prev = -1
	for _ = 1, 50 do
		Tag = Normalize(Tag)
		local Sz = TreeSize(Tag)
		if Sz == Prev then
			break
		end
		Prev = Sz
	end
	return Tag
end

local function CopyTree(Seq)
	local Out = {}
	for Index, Node in cipairs(Seq) do
		local Item = {}
		for Key, Value in cpairs(Node) do
			Item[Key] = Value
		end
		if Node.n == "If" then
			Item.a = CopyTree(Node.a)
			Item.b = CopyTree(Node.b)
		elseif Node.body then
			Item.body = CopyTree(Node.body)
		end
		Out[Index] = Item
	end
	return Out
end

local function InlineTails(Seq, Cont)
	local Index = 1
	while Index <= #Seq do
		local Node = Seq[Index]
		local Nn = Node.n
		if Nn == "If" or Nn == "Block" or Nn == "DoBlock" or Nn == "Loop" or Loopkinds[Nn] then
			local After = {}
			local Exits = false
			for Other = Index + 1, #Seq do
				After[#After + 1] = Seq[Other]
				if IsExitNode(Seq[Other]) then
					Exits = true
					break
				end
			end
			local FullTail = After
			if not Exits and Cont then
				FullTail = {}
				for _, X in cipairs(After) do
					FullTail[#FullTail + 1] = X
				end
				for _, X in cipairs(Cont) do
					FullTail[#FullTail + 1] = X
				end
			elseif not Exits then
				FullTail = nil
			end
			if Node.n == "Block" and FullTail and #FullTail > 0 then
				local Nbr = CountBr(Node.body, Node.label)
				local LastT = FullTail[#FullTail]
				local Simple = true
				for Tail = 1, #FullTail - 1 do
					if FullTail[Tail].n ~= "Stmt" then
						Simple = false
					end
				end
				if Nbr > 0 and Nbr <= 8 and Simple and (LastT.n == "Ret" or LastT.n == "Br") and #FullTail <= 6 then
					local function Sub(Str)
						local Key = 1
						while Key <= #Str do
							local X = Str[Key]
							if X.n == "Br" and X.label == Node.label then
								ctableremove(Str, Key)
								local Cp = CopyTree(FullTail)
								for Tail = #Cp, 1, -1 do
									ctableinsert(Str, Key, Cp[Tail])
								end
								Key = Key + #Cp
							else
								for _, Cs in cipairs(ChildSeqs(X)) do
									Sub(Cs)
								end
								Key = Key + 1
							end
						end
					end
					Sub(Node.body)
				end
			end
			if Loopkinds[Node.n] or Node.n == "Loop" then
				InlineTails(Node.body, nil)
			else
				for _, Cs in cipairs(ChildSeqs(Node)) do
					InlineTails(Cs, FullTail)
				end
			end
		end
		Index = Index + 1
	end
end

local function NewFlagVar()
	return { id = -1, reg = -1, nuse = 2, isFlag = true, inferredName = "flag", defList = {} }
end

local function FlagAssign(F, Code)
	return { n = "Stmt", s = { k = "def", dst = -1, e = Knum(Code), dvar = F, synthetic = true } }
end

local function FlagIs(F, Code)
	return { t = "Cmp", op = "==", a = { t = "R", r = -1, var = F }, b = Knum(Code) }
end

local function LowerBlockLeftover(Node)
	local L = Node.label
	local UsesCross, OuterJumps = false, false
	local function Scan(Str, Depth)
		for _, X in cipairs(Str) do
			if X.n == "Br" and X.label == L then
				if Depth > 0 then
					UsesCross = true
				end
			elseif X.n == "Break" or X.n == "Continue" then
				if Depth == 0 then
					OuterJumps = true
				end
			elseif IsLoopish(X.n) then
				Scan(X.body, Depth + 1)
			else
				for _, Cs in cipairs(ChildSeqs(X)) do
					Scan(Cs, Depth)
				end
			end
		end
	end
	Scan(Node.body, 0)
	local F = (UsesCross or OuterJumps) and NewFlagVar() or nil
	local function Rewrite(Str, Depth)
		local Key = 1
		while Key <= #Str do
			local X = Str[Key]
			if X.n == "Br" and X.label == L then
				if Depth == 0 then
					Str[Key] = { n = "Break" }
				else
					Str[Key] = { n = "Break" }
					ctableinsert(Str, Key, FlagAssign(F, 1))
					Key = Key + 1
				end
			elseif (X.n == "Break" or X.n == "Continue") and Depth == 0 and OuterJumps then
				Str[Key] = { n = "Break" }
				ctableinsert(Str, Key, FlagAssign(F, X.n == "Break" and 2 or 3))
				Key = Key + 1
			elseif IsLoopish(X.n) then
				local Crossed = CountBr(X.body, L) > 0
				Rewrite(X.body, Depth + 1)
				if Crossed then
					ctableinsert(Str, Key + 1, { n = "If", c = FlagIs(F, 1), a = { { n = "Break" } }, b = {} })
					Key = Key + 1
				end
			else
				for _, Cs in cipairs(ChildSeqs(X)) do
					Rewrite(Cs, Depth)
				end
			end
			Key = Key + 1
		end
	end
	Rewrite(Node.body, 0)
	local Out = {}
	if F then
		Out[#Out + 1] = FlagAssign(F, 0)
	end
	Out[#Out + 1] = { n = "DoBlock", body = Node.body, label = L }
	if F and OuterJumps then
		Out[#Out + 1] = { n = "If", c = FlagIs(F, 2), a = { { n = "Break" } }, b = {} }
		Out[#Out + 1] = { n = "If", c = FlagIs(F, 3), a = { { n = "Continue" } }, b = {} }
	end
	return Out
end

local function LowerLoopContinues(Seq)
	for Index = 1, #Seq do
		local Node = Seq[Index]
		for _, Cs in cipairs(ChildSeqs(Node)) do
			LowerLoopContinues(Cs)
		end
		if Loopkinds[Node.n] and Node.label ~= nil and Node.label >= 0 then
			local L = Node.label
			local function CountCross(Str, Depth)
				local Item = 0
				for _, X in cipairs(Str) do
					if X.n == "Br" and X.kind == "cont" and X.label == L and Depth > 0 then
						Item = Item + 1
					elseif IsLoopish(X.n) then
						Item = Item + CountCross(X.body, Depth + 1)
					else
						for _, Cs in cipairs(ChildSeqs(X)) do
							Item = Item + CountCross(Cs, Depth)
						end
					end
				end
				return Item
			end
			if CountCross(Node.body, 0) > 0 then
				local F = NewFlagVar()
				local function Rewrite(Str, Depth)
					local Key = 1
					while Key <= #Str do
						local X = Str[Key]
						if X.n == "Br" and X.kind == "cont" and X.label == L and Depth > 0 then
							Str[Key] = { n = "Break" }
							ctableinsert(Str, Key, FlagAssign(F, 1))
							Key = Key + 1
						elseif IsLoopish(X.n) then
							local Crossed = CountCross(X.body, 0) > 0
							Rewrite(X.body, Depth + 1)
							if Crossed then
								ctableinsert(Str, Key + 1, {
									n = "If",
									c = FlagIs(F, 1),
									a = { { n = (Depth == 0) and "Continue" or "Break" } },
									b = {},
								})
								Key = Key + 1
							end
						else
							for _, Cs in cipairs(ChildSeqs(X)) do
								Rewrite(Cs, Depth)
							end
						end
						Key = Key + 1
					end
				end
				Rewrite(Node.body, 0)
				ctableinsert(Node.body, 1, FlagAssign(F, 0))
			end
		end
	end
end

local function LowerLeftovers(Seq)
	local Out = {}
	for Index = 1, #Seq do
		local Node = Seq[Index]
		for _, Cs in cipairs(ChildSeqs(Node)) do
			local Lowered = LowerLeftovers(Cs)
			for Tail = #Cs, 1, -1 do
				Cs[Tail] = nil
			end
			for Tail = 1, #Lowered do
				Cs[Tail] = Lowered[Tail]
			end
		end
		if Node.n == "Block" then
			for _, X in cipairs(LowerBlockLeftover(Node)) do
				Out[#Out + 1] = X
			end
		else
			Out[#Out + 1] = Node
		end
	end
	return Out
end

local function LowerTree(Tree)
	local Tag = RecognizeSeq(Tree)
	FinalizeLoops(Tag)
	LowerBr(Tag, nil)
	Tag = NormalizeFix(Tag)
	if Cur.debugLower then
		print("-- after first normalize")
		print(Cur.debugLower(Tag))
	end
	InlineTails(Tag, {})
	LowerBr(Tag, nil)
	Tag = NormalizeFix(Tag)
	if Cur.debugLower then
		print("-- after inlineTails")
		print(Cur.debugLower(Tag))
	end
	LowerLoopContinues(Tag)
	Tag = LowerLeftovers(Tag)
	Tag = NormalizeFix(Tag)
	return Tag
end

return {
	AnalyzeCFG = AnalyzeCFG,
	BuildTree = BuildTree,
	LowerTree = LowerTree,
	NormalizeFix = NormalizeFix,
}
end)()

modules["DebugNames"] = (function()
local DebugLocalsByProto = setmetatable({}, { __mode = "k" })

local function DebugNameFor(Proto, Reg, Pc)
	local Raw = Proto.RawProto
	local L = Raw and Raw.Locals
	if not L or not Pc then
		return nil
	end
	local ByReg = DebugLocalsByProto[Raw]
	if not ByReg then
		ByReg = {}
		for Order, Local in cipairs(L) do
			local List = ByReg[Local.Register]
			if not List then
				List = {}
				ByReg[Local.Register] = List
			end
			List[#List + 1] = { localInfo = Local, order = Order }
		end
		for _, List in cpairs(ByReg) do
			ctablesort(List, function(First, Block)
				if First.localInfo.StartPC ~= Block.localInfo.StartPC then
					return First.localInfo.StartPC < Block.localInfo.StartPC
				end
				return First.order < Block.order
			end)
		end
		DebugLocalsByProto[Raw] = ByReg
	end
	local List = ByReg[Reg]
	if not List then
		return nil
	end
	for Index = #List, 1, -1 do
		local Local = List[Index].localInfo
		if Local.StartPC <= Pc and Pc <= Local.EndPC then
			return Local.Name
		end
	end
	return nil
end

return {
	DebugNameFor = DebugNameFor,
}
end)()

modules["MultiAssign"] = (function()
local DebugNames = modules["DebugNames"]
local Inliner = modules["Inliner"]
local Ir = modules["Ir"]
local Liveness = modules["Liveness"]

local DebugNameFor = DebugNames.DebugNameFor
local EffCommute = Inliner.EffCommute
local EffOf = Inliner.EffOf
local StmtDefsAny = Inliner.StmtDefsAny
local Cur = Ir.Cur
local ExprEffect = Ir.ExprEffect
local TermDefs = Ir.TermDefs
local LiveBlocks = Liveness.LiveBlocks
local LiveOutHas = Liveness.LiveOutHas
local ReadsOf = Liveness.ReadsOf
local TermReadsCached = Liveness.TermReadsCached

local MaStore = { set = true, setg = true, setu = true }
local MaMax = 128

local function MaDeadAfter(Block, Status, Expr, Reg)
	local One = { Reg }
	for Node = Expr + 1, #Status do
		local Sx = Status[Node]
		local Rd = ReadsOf(Sx)
		for Tail = 1, #Rd do
			if Rd[Tail] == Reg then
				return false
			end
		end
		if StmtDefsAny(Sx, One) then
			return true
		end
	end
	local Rd = TermReadsCached(Block.term)
	for Tail = 1, #Rd do
		if Rd[Tail] == Reg then
			return false
		end
	end
	local Td = TermDefs(Block.term)
	if Td then
		for Tail = 1, #Td do
			if Td[Tail] == Reg then
				return true
			end
		end
	end
	if Block.loArr == nil and Block.liveOut == nil then
		return false
	end
	return not LiveOutHas(Block, Reg)
end

local function MaTryFold(Block, Status, Index, Proto)
	local NS = #Status
	local Expr = Index
	while Expr < NS and Expr - Index + 1 < MaMax and MaStore[Status[Expr + 1].k] do
		Expr = Expr + 1
	end
	local NRun = Expr - Index + 1
	if NRun < 2 then
		return nil
	end

	local SlotT, SlotS, BareCnt, RunReads = {}, {}, {}, {}
	for Tag = 1, NRun do
		local St = Status[Index + Tag - 1]
		local Ex = St.o
		if Ex ~= nil and Ex.t == "R" then
			BareCnt[Ex.r] = (BareCnt[Ex.r] or 0) + 1
			SlotT[Ex.r] = Tag
			SlotS[Ex.r] = "o"
		end
		Ex = St.key
		if Ex ~= nil and Ex.t == "R" then
			BareCnt[Ex.r] = (BareCnt[Ex.r] or 0) + 1
			SlotT[Ex.r] = Tag
			SlotS[Ex.r] = "key"
		end
		Ex = St.v
		if Ex ~= nil and Ex.t == "R" then
			BareCnt[Ex.r] = (BareCnt[Ex.r] or 0) + 1
			SlotT[Ex.r] = Tag
			SlotS[Ex.r] = "v"
		end
		local Rd = ReadsOf(St)
		for Tail = 1, #Rd do
			local Reg = Rd[Tail]
			RunReads[Reg] = (RunReads[Reg] or 0) + 1
		end
	end

	local RefOpen = Cur.refOpen
	local Absorbed, Mark = {}, 0
	local Tail = Index - 1
	while Tail >= 1 do
		local RegD = Status[Tail]
		local Dk = RegD.k
		if Dk ~= "def" and Dk ~= "mdef" then
			break
		end
		local Dsts = Dk == "def" and { RegD.dst } or RegD.dsts
		local Ok = true
		if Dk == "def" and RegD.e.t == "Closure" then
			local Caps = RegD.e.caps
			for Ci = 1, #Caps do
				local Node = Caps[Ci].node
				if Node and Node.r == RegD.dst then
					Ok = false
				end
			end
		end
		for Di = 1, #Dsts do
			if not Ok then
				break
			end
			local Reg = Dsts[Di]
			if BareCnt[Reg] ~= 1 or RunReads[Reg] ~= 1 then
				Ok = false
				break
			end
			local Ro = RefOpen[Reg]
			if Ro ~= nil and (RegD.pc == nil or Ro[RegD.pc] == true) then
				Ok = false
				break
			end
			for X = Tail + 1, Index - 1 do
				local Sx = Status[X]
				if StmtDefsAny(Sx, Dsts) then
					Ok = false
					break
				end
				local Rd = ReadsOf(Sx)
				for Z = 1, #Rd do
					if Rd[Z] == Reg then
						Ok = false
						break
					end
				end
				if not Ok then
					break
				end
			end
			if not Ok then
				break
			end
			if not MaDeadAfter(Block, Status, Expr, Reg) then
				Ok = false
				break
			end
			if DebugNameFor(Proto, Reg, Status[Index + SlotT[Reg] - 1].pc) then
				Ok = false
				break
			end
		end
		if not Ok then
			break
		end
		Mark = Mark + 1
		Absorbed[Mark] = RegD
		Tail = Tail - 1
	end
	if Mark == 0 then
		return nil
	end
	for First = 1, Mark // 2 do
		Absorbed[First], Absorbed[Mark - First + 1] = Absorbed[Mark - First + 1], Absorbed[First]
	end

	local G, TailK = 0, nil
	for First = 1, Mark do
		local RegD = Absorbed[First]
		if RegD.k == "def" then
			local Tag = SlotT[RegD.dst]
			if Tag > G then
				G = Tag
			end
		else
			local Ds = RegD.dsts
			local Key = #Ds
			if First ~= Mark or Key < 2 then
				return nil
			end
			local T1 = SlotT[Ds[1]]
			for Di = 1, Key do
				local Reg = Ds[Di]
				if SlotS[Reg] ~= "v" or SlotT[Reg] ~= T1 + Di - 1 then
					return nil
				end
			end
			TailK = Key
			if T1 + Key - 1 > G then
				G = T1 + Key - 1
			end
		end
	end
	if G < 2 then
		return nil
	end
	if TailK and SlotT[Absorbed[Mark].dsts[TailK]] ~= G then
		return nil
	end

	local function SlotPos(Tag, Name)
		if Name == "o" then
			return 2 * (Tag - 1) + 1
		end
		if Name == "key" then
			return 2 * (Tag - 1) + 2
		end
		return 2 * G + Tag
	end
	local PosA, PrevPos = {}, 0
	local IsAbs = {}
	local Slotcode = { o = 0, key = 1, v = 2 }
	for First = 1, Mark do
		local RegD = Absorbed[First]
		local Ds = RegD.k == "def" and { RegD.dst } or RegD.dsts
		local Pos = SlotPos(SlotT[Ds[1]], SlotS[Ds[1]])
		if Pos <= PrevPos then
			return nil
		end
		PrevPos = Pos
		PosA[First] = Pos
		for Di = 1, #Ds do
			IsAbs[SlotT[Ds[Di]] * 3 + Slotcode[SlotS[Ds[Di]]]] = true
		end
	end

	local Items, NItems, Oc = {}, 0, 0
	for First = 1, Mark do
		Oc = Oc + 1
		local Rd, Wr = EffOf(Absorbed[First])
		if Rd or Wr then
			NItems = NItems + 1
			Items[NItems] = { Oc, PosA[First], Rd, Wr }
		end
	end
	for Tag = 1, G do
		local St = Status[Index + Tag - 1]
		for Ci = 0, 2 do
			local Name = (Ci == 0 and "o") or (Ci == 1 and "key") or "v"
			local Ex = St[Name]
			if Ex ~= nil and not IsAbs[Tag * 3 + Ci] then
				Oc = Oc + 1
				local Rd, Wr = ExprEffect(Ex)
				if Rd or Wr then
					NItems = NItems + 1
					Items[NItems] = { Oc, SlotPos(Tag, Name), Rd, Wr }
				end
			end
		end
		Oc = Oc + 1
		NItems = NItems + 1
		Items[NItems] = { Oc, 3 * G + Tag, true, true }
	end
	for X = 1, NItems do
		local Ix = Items[X]
		for Peer = 1, NItems do
			local Iy = Items[Peer]
			if Ix[1] < Iy[1] and Ix[2] > Iy[2] and not EffCommute(Ix[3], Ix[4], Iy[3], Iy[4]) then
				return nil
			end
		end
	end

	local Repl = {}
	local TailExpr
	for First = 1, Mark do
		local RegD = Absorbed[First]
		if RegD.k == "def" then
			local Tag = SlotT[RegD.dst]
			local Rp = Repl[Tag]
			if not Rp then
				Rp = {}
				Repl[Tag] = Rp
			end
			Rp[SlotS[RegD.dst]] = RegD.e
		else
			TailExpr = RegD.e
		end
	end
	local Stores, Vals, Nv = {}, {}, 0
	for Tag = 1, G do
		local St = Status[Index + Tag - 1]
		local Ns = { k = St.k, o = St.o, key = St.key, name = St.name, i = St.i, pc = St.pc, _rd = nil, _ef = nil }
		local Rp = Repl[Tag]
		if Rp then
			if Rp.o then
				Ns.o = Rp.o
			end
			if Rp.key then
				Ns.key = Rp.key
			end
		end
		Stores[Tag] = Ns
		if TailK and Tag >= G - TailK + 1 then
			if Tag == G - TailK + 1 then
				Nv = Nv + 1
				Vals[Nv] = TailExpr
			end
		else
			Nv = Nv + 1
			Vals[Nv] = (Rp and Rp.v) or St.v
		end
	end
	return { k = "massign", stores = Stores, vals = Vals, pc = Status[Index].pc, _rd = nil, _ef = nil },
		Index - Mark,
		Index + G - 1
end

local function MaFoldMdefMoves(Block, Status, Proto)
	local RefOpen = Cur.refOpen
	local Node = 1
	while Node < #Status do
		local M = Status[Node]
		if M.k == "mdef" then
			local Ds = M.dsts
			local Key = #Ds
			local Peer = Node + 1
			local Targets, MovePc, NMoves, Ok = {}, {}, 0, true
			for Qd = 1, Key do
				local Mv = Status[Peer]
				local Data = Ds[Qd]
				if Mv ~= nil and Mv.k == "def" and Mv.e.t == "R" and Mv.e.r == Data and Mv.dst ~= Data then
					Targets[Qd] = Mv.dst
					MovePc[Qd] = Mv.pc
					NMoves = NMoves + 1
					Peer = Peer + 1
				else
					Targets[Qd] = false
				end
			end
			local LastMove = Peer - 1
			if NMoves > 0 then
				for Qd = 1, Key do
					local Data = Ds[Qd]
					local Tag = Targets[Qd]
					if not MaDeadAfter(Block, Status, LastMove, Data) then
						Ok = false
						break
					end
					for Z = Node + 1, LastMove do
						local Mv = Status[Z]
						if Mv.e.r == Data and not (Tag and Mv.dst == Tag) then
							Ok = false
							break
						end
						if Mv.dst == Data then
							Ok = false
							break
						end
					end
					if not Ok then
						break
					end
					if Tag then
						local MvPc = MovePc[Qd]
						local Ro = RefOpen[Tag]
						if Ro ~= nil and (MvPc == nil or Ro[MvPc] == true) then
							Ok = false
							break
						end
						for Qe = 1, Key do
							if Qe ~= Qd and (Tag == Ds[Qe] or Tag == Targets[Qe]) then
								Ok = false
								break
							end
						end
						if not Ok then
							break
						end
						if DebugNameFor(Proto, Data, MvPc) then
							Ok = false
							break
						end
					end
				end
			else
				Ok = false
			end
			if Ok then
				for Qd = 1, Key do
					if Targets[Qd] then
						Ds[Qd] = Targets[Qd]
					end
				end
				local Drop = LastMove - Node
				local NS = #Status
				for Z = LastMove + 1, NS do
					Status[Z - Drop] = Status[Z]
				end
				for Z = NS - Drop + 1, NS do
					Status[Z] = nil
				end
				M._ef = nil
			end
		end
		Node = Node + 1
	end
end

local function FoldMultiAssign(Cfg, Proto)
	local Blocks = LiveBlocks(Cfg)
	for Bi = 1, #Blocks do
		local Block = Blocks[Bi]
		local Status = Block.stmts
		MaFoldMdefMoves(Block, Status, Proto)
		local Index = 2
		while Index < #Status do
			if
				MaStore[Status[Index].k]
				and MaStore[Status[Index + 1].k]
				and (Status[Index - 1].k == "def" or Status[Index - 1].k == "mdef")
			then
				local Ns, From, To = MaTryFold(Block, Status, Index, Proto)
				if Ns then
					Status[From] = Ns
					local Drop, NS = To - From, #Status
					for Node = To + 1, NS do
						Status[Node - Drop] = Status[Node]
					end
					for Node = NS - Drop + 1, NS do
						Status[Node] = nil
					end
					Index = From + 1
				else
					while Index <= #Status and MaStore[Status[Index].k] do
						Index = Index + 1
					end
				end
			else
				Index = Index + 1
			end
		end
	end
end

return {
	FoldMultiAssign = FoldMultiAssign,
}
end)()

modules["Printer"] = (function()
local DebugNames = modules["DebugNames"]
local Deserializer = modules["Deserializer"]
local Ir = modules["Ir"]
local Lifter = modules["Lifter"]
local MultiAssign = modules["MultiAssign"]
local Simplifier = modules["Simplifier"]
local Structurer = modules["Structurer"]
local Webs = modules["Webs"]

local DebugNameFor = DebugNames.DebugNameFor
local BuildInstructionRecords = Deserializer.BuildInstructionRecords
local Cur = Ir.Cur
local FmtNumber = Ir.FmtNumber
local FmtString = Ir.FmtString
local ForEachChild2 = Ir.ForEachChild2
local ForEachStmtExpr = Ir.ForEachStmtExpr
local IsIdent = Ir.IsIdent
local KNil = Ir.KNil
local Keywords2 = Ir.Keywords2
local Lift = Lifter.Lift
local FoldMultiAssign = MultiAssign.FoldMultiAssign
local SimplifyCFG = Simplifier.SimplifyCFG
local AnalyzeCFG = Structurer.AnalyzeCFG
local BuildTree = Structurer.BuildTree
local LowerTree = Structurer.LowerTree
local NormalizeFix = Structurer.NormalizeFix
local BuildWebs = Webs.BuildWebs

local Prec = {
	["or"] = 1,
	["and"] = 2,
	cmp = 3,
	concat = 4,
	add = 5,
	mul = 6,
	unary = 7,
	pow = 8,
	atom = 10,
}

local Binprec = { ["+"] = 5, ["-"] = 5, ["*"] = 6, ["/"] = 6, ["//"] = 6, ["%"] = 6, ["^"] = 8 }
local Ind = "    "
local IndentCache = {}

local function IndentStr(Ind2)
	local Str = IndentCache[Ind2]
	if Str == nil then
		Str = cstringrep(Ind, Ind2)
		IndentCache[Ind2] = Str
	end
	return Str
end

local function StringConstantValue(Node)
	if Node and Node.t == "K" and Node.kind == "str" then
		return Node.v
	end
	return nil
end

local CapAbbrevCache = {}

local function CapAbbrev(Name)
	local Cached = CapAbbrevCache[Name]
	if Cached ~= nil then
		return Cached or nil
	end
	local Out = {}
	for Index = 1, #Name do
		local Ch = cstringsub(Name, Index, Index)
		if Ch >= "A" and Ch <= "Z" then
			Out[#Out + 1] = Ch
		end
	end
	local Abbrev = #Out > 0 and ctableconcat(Out) or false
	CapAbbrevCache[Name] = Abbrev
	return Abbrev or nil
end

local CtorResultName = {
	Vector2 = "vect2",
	Vector3 = "vect3",
	Vector3int16 = "vect3i16",
	Vector2int16 = "vect2i16",
	CFrame = "cf",
	UDim = "udim",
	UDim2 = "udim2",
	Rect = "rect",
	NumberRange = "numrange",
	NumberSequence = "numseq",
	NumberSequenceKeypoint = "numseqkp",
	ColorSequence = "colorseq",
	ColorSequenceKeypoint = "colorseqkp",
	Color3 = "color3",
	BrickColor = "brickColor",
	TweenInfo = "tweenInfo",
	RaycastParams = "raycastParams",
	OverlapParams = "overlapParams",
	PhysicalProperties = "physprops",
	Faces = "faces",
	Axes = "axes",
}

local MCallArg1Fallback = {
	GetService = "service",
	WaitForChild = "child",
	FindFirstChild = "child",
	FindFirstChildOfClass = "child",
	FindFirstChildWhichIsA = "child",
	FindFirstAncestor = "ancestor",
	FindFirstAncestorOfClass = "ancestor",
	FindFirstAncestorWhichIsA = "ancestor",
	GetAttribute = "attribute",
	GetTagged = "tagged",
}

local MCallDirectName = {
	Connect = "connection",
	connect = "connection",
	Once = "connection",
	ConnectParallel = "connection",
	Clone = "clone",
	LoadAnimation = "animationTrack",
	GetChildren = "children",
	GetDescendants = "descendants",
	GetPlayers = "players",
	GetPlayingAnimationTracks = "playingTracks",
	GetPartsInPart = "parts",
	GetPartBoundsInBox = "parts",
	GetPartBoundsInRadius = "parts",
	GetTouchingParts = "touchingParts",
	GetConnectedParts = "connectedParts",
	GetBoundingBox = "boundingBox",
	GetExtentsSize = "extentsSize",
	GetScale = "scale",
	GetPivot = "pivot",
	GetPrimaryPartCFrame = "primaryCFrame",
	GetFullName = "fullName",
	GetAttributes = "attributes",
	GetTags = "tags",
	GetMouse = "mouse",
	GetState = "state",
	GetVelocityAtPosition = "velocity",
	GetAsync = "response",
	PostAsync = "response",
	RequestAsync = "response",
	JSONDecode = "decoded",
	JSONEncode = "encoded",
	Raycast = "raycastResult",
	Blockcast = "raycastResult",
	Spherecast = "raycastResult",
	Shapecast = "raycastResult",
	IsUserFeatureEnabled = "featureEnabled",
	IsDescendantOf = "isDescendant",
	IsAncestorOf = "isAncestor",
	GetPlayerFromCharacter = "player",
	GetCharacterAppearanceAsync = "appearance",
	Wait = "result",
	wait = "result",
}

local LibCallTypeName = {
	math = "number",
	bit32 = "number",
	string = "string",
	table = "table",
	buffer = "buffer",
}

local GlobalCallTypeName = {
	tonumber = "number",
	tostring = "string",
	typeof = "typeName",
	type = "typeName",
	tick = "number",
	time = "number",
	elapsedTime = "number",
}

local MCallDerivedCache = {}

local function DeriveMCallMethodName(Method)
	local Cached = MCallDerivedCache[Method]
	if Cached ~= nil then
		return Cached or nil
	end
	local Derived = false
	local Len = #Method
	if Len > 3 and cstringsub(Method, 1, 3) == "Get" then
		local B4 = cstringbyte(Method, 4)
		if B4 and B4 >= 65 and B4 <= 90 then
			local Rest = cstringlower(cstringsub(Method, 4, 4)) .. cstringsub(Method, 5)
			if #Rest <= 24 and IsIdent(Rest) then
				Derived = Rest
			end
		end
	elseif Len > 2 and cstringsub(Method, 1, 2) == "Is" then
		local B3 = cstringbyte(Method, 3)
		if B3 and B3 >= 65 and B3 <= 90 then
			local Rest = "is" .. cstringsub(Method, 3)
			if #Rest <= 24 and IsIdent(Rest) then
				Derived = Rest
			end
		end
	elseif Len > 3 and cstringsub(Method, 1, 3) == "Has" then
		local B4 = cstringbyte(Method, 4)
		if B4 and B4 >= 65 and B4 <= 90 then
			local Rest = "has" .. cstringsub(Method, 4)
			if #Rest <= 24 and IsIdent(Rest) then
				Derived = Rest
			end
		end
	end
	MCallDerivedCache[Method] = Derived
	return Derived or nil
end

local function InferredNameFor(Expr, Depth)
	if not Expr then
		return nil
	end
	local Tag = Expr.t
	if Tag == "Idx" then
		local Name = StringConstantValue(Expr.k)
		if Name and IsIdent(Name) then
			if Name == "new" and Expr.o and Expr.o.t == "G" then
				local Abbrev = CapAbbrev(Expr.o.name)
				if Abbrev then
					return Abbrev .. "new"
				end
			end
			return Name
		end
		return "item"
	elseif Tag == "MCall" then
		local Method = Expr.n
		local Arg1Fallback = MCallArg1Fallback[Method]
		if Arg1Fallback then
			local Arg1 = Expr.a[1] and StringConstantValue(Expr.a[1])
			if Arg1 and #Arg1 <= 32 and IsIdent(Arg1) then
				return Arg1
			end
			return Arg1Fallback
		elseif Method == "GetPropertyChangedSignal" or Method == "GetAttributeChangedSignal" then
			local Arg1 = Expr.a[1] and StringConstantValue(Expr.a[1])
			if Arg1 and #Arg1 <= 24 and IsIdent(Arg1) then
				return Arg1 .. "Changed"
			end
			return "signal"
		elseif Method == "IsA" then
			local Arg1 = Expr.a[1] and StringConstantValue(Expr.a[1])
			if Arg1 and #Arg1 <= 24 and IsIdent(Arg1) then
				return "is" .. Arg1
			end
			return "isA"
		elseif Method == "HasTag" then
			local Arg1 = Expr.a[1] and StringConstantValue(Expr.a[1])
			if Arg1 and #Arg1 <= 24 and IsIdent(Arg1) then
				return "has" .. Arg1
			end
			return "hasTag"
		elseif Method == "Create" then
			local Obj = Expr.o
			if Obj and Obj.t == "MCall" and Obj.n == "GetService" and StringConstantValue(Obj.a[1]) == "TweenService" then
				return "tween"
			end
			return "created"
		end
		local Direct = MCallDirectName[Method]
		if Direct then
			return Direct
		end
		local Derived = DeriveMCallMethodName(Method)
		if Derived then
			return Derived
		end
		return "result"
	elseif Tag == "Call" then
		local Func = Expr.f
		if Func and Func.t == "Idx" and Func.o and Func.o.t == "G" then
			local LibName = Func.o.name
			local FieldName = StringConstantValue(Func.k)
			if LibName == "Instance" and FieldName == "new" then
				local Name = Expr.a[1] and StringConstantValue(Expr.a[1])
				if Name and IsIdent(Name) then
					return Name
				end
			elseif FieldName == "new" and CtorResultName[LibName] then
				return CtorResultName[LibName]
			elseif LibCallTypeName[LibName] then
				return LibCallTypeName[LibName]
			end
		elseif Func and Func.t == "G" then
			local GName = Func.name
			if GName == "require" and #Expr.a == 1 then
				local Arg = Expr.a[1]
				if Arg and Arg.t == "MCall" and (Arg.n == "WaitForChild" or Arg.n == "FindFirstChild") then
					local Name = Arg.a[1] and StringConstantValue(Arg.a[1])
					if Name and IsIdent(Name) then
						return Name
					end
				elseif Arg and Arg.t == "Idx" then
					local Name = StringConstantValue(Arg.k)
					if Name and IsIdent(Name) then
						return Name
					end
				end
			elseif GlobalCallTypeName[GName] then
				return GlobalCallTypeName[GName]
			elseif #GName > 3 and cstringsub(GName, 1, 3) == "get" then
				local B4 = cstringbyte(GName, 4)
				if B4 and B4 >= 65 and B4 <= 90 then
					local Rest = cstringlower(cstringsub(GName, 4, 4)) .. cstringsub(GName, 5)
					if #Rest <= 24 and IsIdent(Rest) then
						return Rest
					end
				end
			end
		end
		return "result"
	elseif Tag == "Table" then
		return "table"
	elseif Tag == "K" then
		local Kind = Expr.kind
		if Kind == "str" then
			local Val = Expr.v
			if ctype(Val) == "string" and #Val > 0 and #Val <= 10 and IsIdent(Val) then
				return Val
			end
			return "string"
		elseif Kind == "num" or Kind == "int" then
			return "number"
		elseif Kind == "bool" then
			return "boolean"
		elseif Kind == "vec" then
			return "vector"
		elseif Kind == "nil" then
			return "value"
		end
	elseif Tag == "Bin" or Tag == "Neg" then
		return "number"
	elseif Tag == "Len" then
		return "length"
	elseif Tag == "Cmp" or Tag == "Not" then
		return "boolean"
	elseif Tag == "Concat" then
		return "string"
	elseif Tag == "Closure" then
		return "func"
	elseif (Tag == "And" or Tag == "Or") and (Depth or 0) < 3 then
		return InferredNameFor(Expr.b, (Depth or 0) + 1) or InferredNameFor(Expr.a, (Depth or 0) + 1)
	elseif Tag == "IfElse" and (Depth or 0) < 3 then
		local A = InferredNameFor(Expr.a, (Depth or 0) + 1)
		local B = InferredNameFor(Expr.b, (Depth or 0) + 1)
		if A == B then
			return A
		end
		if A and A ~= "value" then
			return A
		end
		if B and B ~= "value" then
			return B
		end
		return "value"
	end
	return nil
end

local function Protect(Callback)
	if Cur.noCatch then
		return true, Callback()
	end
	return pcall(Callback)
end

local function NewFuncCtx(Script, Proto, ParentCtx, UpvarObjs)
	local Used = {}
	setmetatable(Used, { __index = ParentCtx and ParentCtx.used or nil })
	return {
		script = Script,
		proto = Proto,
		used = Used,
		nextSuffix = {},
		upvals = UpvarObjs or {},
		parent = ParentCtx,
	}
end

local function UniqueName(Fctx, Base, PreserveOriginal)
	local Used = Fctx.used
	local Globals = Fctx.script.globals
	local Reserved = Fctx.script.reserved
	if not (Used[Base] or Keywords2[Base] or Globals[Base] or (not PreserveOriginal and Reserved[Base])) then
		Used[Base] = true
		return Base
	end
	local NextSuffix = Fctx.nextSuffix
	local Count = NextSuffix[Base] or ((Used[Base] and not Keywords2[Base] and not Globals[Base]) and 2 or 1)
	local Name = Base .. Count
	while Used[Name] or Keywords2[Name] or Globals[Name] or Reserved[Name] do
		Count = Count + 1
		Name = Base .. Count
	end
	NextSuffix[Base] = Count + 1
	Used[Name] = true
	return Name
end

local function AssignName(Fctx, Value, Prefix)
	if Value.name then
		return Value.name
	end
	if
		Value.nuse == 0
		and not Value.isParam
		and not Value.refCaptured
		and not Value.debugName
		and not Value.inferredNameOriginal
	then
		Value.name = "_"
		return Value.name
	end
	local Base = Value.debugName
	local PreserveOriginal = false
	if Base and IsIdent(Base) then
		PreserveOriginal = true
	elseif Value.inferredName and IsIdent(Value.inferredName) then
		Base = Value.inferredName
		PreserveOriginal = Value.inferredNameOriginal == true
	else
		Base = nil
	end
	if not Base then
		if Prefix == "p" then
			local NextSuffix = Fctx.nextSuffix
			local Count = NextSuffix.p or 1
			local Used = Fctx.used
			local Globals = Fctx.script.globals
			local Reserved = Fctx.script.reserved
			local Name = "p" .. Count
			while Used[Name] or Globals[Name] or Keywords2[Name] or Reserved[Name] do
				Count = Count + 1
				Name = "p" .. Count
			end
			NextSuffix.p = Count + 1
			Used[Name] = true
			Value.name = Name
			return Name
		end
		Base = Prefix == "v" and "value" or Prefix
		PreserveOriginal = false
	end
	Value.name = UniqueName(Fctx, Base, PreserveOriginal)
	return Value.name
end

local ExprStr, PrintFunctionBody

local AlwaysTruthyCalls = {
	["Color3.fromRGB"] = true,
	["Color3.fromHSV"] = true,
	["Color3.new"] = true,
}

local function IsAlwaysTruthy(Expr)
	if Expr.t == "K" then
		return Expr.kind ~= "nil" and not (Expr.kind == "bool" and Expr.v == false)
	end
	if Expr.t == "Table" or Expr.t == "Closure" then
		return true
	end
	if
		Expr.t == "Call"
		and Expr.f
		and Expr.f.t == "Idx"
		and Expr.f.o
		and Expr.f.o.t == "G"
		and Expr.f.k
		and Expr.f.k.t == "K"
		and Expr.f.k.kind == "str"
	then
		return AlwaysTruthyCalls[Expr.f.o.name .. "." .. Expr.f.k.v] == true
	end
	return false
end

local function IsPrefixAtom(Expr)
	local Tag = Expr.t
	return Tag == "R" or Tag == "G" or Tag == "U" or Tag == "Idx" or Tag == "Call" or Tag == "MCall"
end

local SelfParen =
	{ Bin = true, Cmp = true, And = true, Or = true, Not = true, Neg = true, Len = true, Concat = true, IfElse = true }

local function PrefixWrap(Expr, Str)
	if IsPrefixAtom(Expr) or SelfParen[Expr.t] then
		return Str
	end
	return "(" .. Str .. ")"
end

local function NameOfVar(Fctx, Value)
	if not Value then
		return "_unknown"
	end
	while Value.alias do
		Value = Value.alias
	end
	if Value.name then
		return Value.name
	end
	return AssignName(Fctx, Value, "v")
end

local function KeyStr(Fctx, Key, Ind)
	if Key.t == "K" and Key.kind == "str" and IsIdent(Key.v) then
		return nil, Key.v
	end
	return ExprStr(Fctx, Key, 0, Ind), nil
end

local function ListStr(Fctx, List, Ind, ForceTailParen)
	local Parts = {}
	local Count = #List
	for Index = 1, Count do
		local Expr = List[Index]
		local Str = ExprStr(Fctx, Expr, 0, Ind)
		if Index == Count and (Expr.t == "Call" or Expr.t == "MCall" or Expr.t == "Vararg") and Expr.multi == false then
			Str = "(" .. Str .. ")"
		end
		Parts[#Parts + 1] = Str
	end
	return ctableconcat(Parts, ", ")
end

local function WrapIf(Cond, Str)
	if Cond then
		return "(" .. Str .. ")"
	end
	return Str
end

function ExprStr(Fctx, Expr, MinPrec, Ind2)
	Ind2 = Ind2 or 0
	local Tag = Expr.t
	if Tag == "R" then
		return NameOfVar(Fctx, Expr.var)
	elseif Tag == "K" then
		local Key = Expr.kind
		if Key == "nil" then
			return "nil"
		elseif Key == "bool" then
			return Expr.v and "true" or "false"
		elseif Key == "num" then
			local Str = FmtNumber(Expr.v)
			if (Expr.v < 0 or Str:sub(1, 1) == "-") and MinPrec > Prec.unary then
				return "(" .. Str .. ")"
			end
			return Str
		elseif Key == "str" then
			return FmtString(Expr.v)
		elseif Key == "int" then
			return ctostring(Expr.v) .. "i"
		elseif Key == "vec" then
			local Value = Expr.v
			if ctype(Value) == "table" then
				return cstringformat(
					"Vector3.new(%s, %s, %s)",
					FmtNumber(Value[1] or Value.X or 0),
					FmtNumber(Value[2] or Value.Y or 0),
					FmtNumber(Value[3] or Value.Z or 0)
				)
			end
			return "nil --[[vector]]"
		end
		return "nil --[[" .. ctostring(Expr.v) .. "]]"
	elseif Tag == "G" then
		if IsIdent(Expr.name) then
			return Expr.name
		end
		return "_G[" .. FmtString(ctostring(Expr.name)) .. "]"
	elseif Tag == "U" then
		local Upval = Fctx.upvals[Expr.i + 1]
		if Upval then
			if Upval.name then
				return Upval.name
			end
			return NameOfVar(Fctx, Upval)
		end
		return "upval" .. ctostring(Expr.i)
	elseif Tag == "Idx" then
		local Object = Expr.o
		local Os = PrefixWrap(Object, ExprStr(Fctx, Object, Prec.atom, Ind2))
		local Ks, Field = KeyStr(Fctx, Expr.k, Ind2)
		if Field then
			return Os .. "." .. Field
		end
		return Os .. "[" .. Ks .. "]"
	elseif Tag == "Call" then
		local Func = Expr.f
		local Fs = PrefixWrap(Func, ExprStr(Fctx, Func, Prec.atom, Ind2))
		return Fs .. "(" .. ListStr(Fctx, Expr.a, Ind2) .. ")"
	elseif Tag == "MCall" then
		local Object = Expr.o
		local Os = PrefixWrap(Object, ExprStr(Fctx, Object, Prec.atom, Ind2))
		if IsIdent(Expr.n) then
			return Os .. ":" .. Expr.n .. "(" .. ListStr(Fctx, Expr.a, Ind2) .. ")"
		end
		local Args = ListStr(Fctx, Expr.a, Ind2)
		return Os .. "[" .. FmtString(Expr.n) .. "](" .. Os .. (Args ~= "" and (", " .. Args) or "") .. ")"
	elseif Tag == "Bin" then
		local Pos = Binprec[Expr.op]
		local Lp, Rp = Pos, Pos + 1
		if Expr.op == "^" then
			Lp, Rp = Pos + 1, Pos
		end
		local Str = ExprStr(Fctx, Expr.a, Lp, Ind2) .. " " .. Expr.op .. " " .. ExprStr(Fctx, Expr.b, Rp, Ind2)
		return WrapIf(Pos < MinPrec, Str)
	elseif Tag == "Cmp" then
		local Op = Expr.op
		local First, Block = Expr.a, Expr.b
		if First.t == "K" and Block.t ~= "K" then
			if Op == "<" then
				First, Block, Op = Block, First, ">"
			elseif Op == "<=" then
				First, Block, Op = Block, First, ">="
			end
		end
		local Str = ExprStr(Fctx, First, Prec.cmp + 1, Ind2)
			.. " "
			.. Op
			.. " "
			.. ExprStr(Fctx, Block, Prec.cmp + 1, Ind2)
		return WrapIf(Prec.cmp < MinPrec, Str)
	elseif Tag == "And" then
		local Str = ExprStr(Fctx, Expr.a, Prec["and"], Ind2) .. " and " .. ExprStr(Fctx, Expr.b, Prec["and"], Ind2)
		return WrapIf(Prec["and"] < MinPrec, Str)
	elseif Tag == "Or" then
		local Str = ExprStr(Fctx, Expr.a, Prec["or"], Ind2) .. " or " .. ExprStr(Fctx, Expr.b, Prec["or"], Ind2)
		return WrapIf(Prec["or"] < MinPrec, Str)
	elseif Tag == "Not" then
		local Str = "not " .. ExprStr(Fctx, Expr.a, Prec.unary, Ind2)
		return WrapIf(Prec.unary < MinPrec, Str)
	elseif Tag == "Neg" then
		local Inner = ExprStr(Fctx, Expr.a, Prec.unary, Ind2)
		if Inner:sub(1, 1) == "-" then
			Inner = "(" .. Inner .. ")"
		end
		return WrapIf(Prec.unary < MinPrec, "-" .. Inner)
	elseif Tag == "Len" then
		return WrapIf(Prec.unary < MinPrec, "#" .. ExprStr(Fctx, Expr.a, Prec.unary, Ind2))
	elseif Tag == "Concat" then
		local Parts = {}
		for Index, Node in cipairs(Expr.l) do
			Parts[Index] = ExprStr(Fctx, Node, (Index == #Expr.l) and Prec.concat or (Prec.concat + 1), Ind2)
		end
		return WrapIf(Prec.concat < MinPrec, ctableconcat(Parts, " .. "))
	elseif Tag == "IfElse" then
		local Str
		if IsAlwaysTruthy(Expr.a) then
			Str = ExprStr(Fctx, Expr.c, Prec["and"], Ind2)
				.. " and "
				.. ExprStr(Fctx, Expr.a, Prec["and"], Ind2)
				.. " or "
				.. ExprStr(Fctx, Expr.b, Prec["or"], Ind2)
		elseif IsAlwaysTruthy(Expr.b) then
			Str = "not "
				.. ExprStr(Fctx, Expr.c, Prec.unary, Ind2)
				.. " and "
				.. ExprStr(Fctx, Expr.b, Prec["and"], Ind2)
				.. " or "
				.. ExprStr(Fctx, Expr.a, Prec["or"], Ind2)
		else
			Str = "if "
				.. ExprStr(Fctx, Expr.c, 0, Ind2)
				.. " then "
				.. ExprStr(Fctx, Expr.a, 0, Ind2)
				.. " else "
				.. ExprStr(Fctx, Expr.b, 0, Ind2)
		end
		return WrapIf(MinPrec > 0, Str)
	elseif Tag == "Vararg" then
		return "..."
	elseif Tag == "Table" then
		if #Expr.items == 0 then
			return "{}"
		end
		local Items = {}
		local Multi = false
		for _, It in cipairs(Expr.items) do
			local Vs = ExprStr(Fctx, It.v or KNil(), 0, Ind2 + 1)
			if Vs:find("\n", 1, true) then
				Multi = true
			end
			if It.k then
				local Ks, Field = KeyStr(Fctx, It.k, Ind2 + 1)
				if Field then
					Items[#Items + 1] = Field .. " = " .. Vs
				else
					Items[#Items + 1] = "[" .. Ks .. "] = " .. Vs
				end
			else
				local Last = (It == Expr.items[#Expr.items])
				if Last and (It.v.t == "Call" or It.v.t == "MCall" or It.v.t == "Vararg") and It.v.multi == false then
					Vs = "(" .. Vs .. ")"
				end
				Items[#Items + 1] = Vs
			end
		end
		local One = "{" .. ctableconcat(Items, ", ") .. "}"
		if not Multi and #One <= 100 then
			return One
		end
		local Pad = IndentStr(Ind2 + 1)
		return "{\n" .. Pad .. ctableconcat(Items, ",\n" .. Pad) .. ",\n" .. IndentStr(Ind2) .. "}"
	elseif Tag == "Closure" then
		return PrintFunctionBody(Fctx, Expr, Ind2)
	elseif Tag == "Unsup" then
		return "nil --[[" .. Expr.text .. "]]"
	elseif Tag == "FNPrep" or Tag == "FNLoop" or Tag == "FGLoop" then
		return "nil --[[loop marker]]"
	end
	return "nil --[[unknown expr " .. ctostring(Tag) .. "]]"
end

local function EachVarRef(Expr, Callback)
	if Expr.t == "R" then
		if Expr.var then
			Callback(Expr.var)
		end
		return
	end
	ForEachChild2(Expr, EachVarRef, Callback)
end

local function PlanDeclarations(Root, ParamVars)
	local Scope = {}
	local Occ = {}
	local Order = {}
	local function Add(Value, Seq, Idx)
		local Local = Occ[Value]
		if not Local then
			Local = {}
			Occ[Value] = Local
			Order[#Order + 1] = Value
		end
		Local[#Local + 1] = { Seq, Idx }
	end
	local WalkSeq
	local function ExprOcc(Expr, Seq, Idx)
		if Expr.t == "R" then
			local Value = Expr.var
			if Value then
				Add(Value, Seq, Idx)
			end
			return
		end
		ForEachChild2(Expr, ExprOcc, Seq, Idx)
	end
	local function WalkNode(Node, Seq, Index)
		local Count = Node.n
		if Count == "Stmt" then
			local Str = Node.s
			ForEachStmtExpr(Str, ExprOcc, Seq, Index)
			if Str.k == "def" then
				Add(Str.dvar, Seq, Index)
			elseif Str.k == "mdef" then
				for _, Value in cipairs(Str.dvars) do
					Add(Value, Seq, Index)
				end
			elseif Str.k == "ncdef" then
				Add(Str.fvar, Seq, Index)
				Add(Str.svar, Seq, Index)
			end
		elseif Count == "If" then
			ExprOcc(Node.c, Seq, Index)
			WalkSeq(Node.a, Seq, Index)
			WalkSeq(Node.b, Seq, Index)
		elseif Count == "While" then
			ExprOcc(Node.c, Seq, Index)
			WalkSeq(Node.body, Seq, Index)
		elseif Count == "Repeat" then
			WalkSeq(Node.body, Seq, Index)
			ExprOcc(Node.c, Node.body, #Node.body + 1)
		elseif Count == "LoopT" or Count == "DoBlock" or Count == "Block" then
			WalkSeq(Node.body, Seq, Index)
		elseif Count == "ForN" then
			for _, Op in cipairs(Node.prep.ops) do
				ExprOcc(Op, Seq, Index)
			end
			Node.prep.var.loopHeader = true
			WalkSeq(Node.body, Seq, Index)
		elseif Count == "ForG" then
			for _, Expr in cipairs(Node.explist) do
				ExprOcc(Expr, Seq, Index)
			end
			for _, Value in cipairs(Node.c.vars) do
				Value.loopHeader = true
			end
			WalkSeq(Node.body, Seq, Index)
		elseif Count == "Ret" then
			for _, Expr in cipairs(Node.vals) do
				ExprOcc(Expr, Seq, Index)
			end
		end
	end
	function WalkSeq(Seq, Parent, Idx)
		Scope[Seq] = { parent = Parent, idx = Idx, depth = Parent and (Scope[Parent].depth + 1) or 0 }
		for Index, Node in cipairs(Seq) do
			WalkNode(Node, Seq, Index)
		end
	end
	WalkSeq(Root, nil, nil)

	local DeclsAt = {}
	local Declared = {}
	local function Place(Value, Seq, Idx)
		local ByIdx = DeclsAt[Seq]
		if not ByIdx then
			ByIdx = {}
			DeclsAt[Seq] = ByIdx
		end
		local Local = ByIdx[Idx]
		if not Local then
			Local = {}
			ByIdx[Idx] = Local
		end
		Local[#Local + 1] = Value
	end
	for _, Value in cipairs(Order) do
		if not Value.isParam and not Value.loopHeader and not Value.isLoopVar then
			local List = Occ[Value]
			local Status = List[1][1]
			for Other = 2, #List do
				local T = List[Other][1]
				local First, Block = Status, T
				while Scope[First].depth > Scope[Block].depth do
					First = Scope[First].parent
				end
				while Scope[Block].depth > Scope[First].depth do
					Block = Scope[Block].parent
				end
				while First ~= Block do
					First = Scope[First].parent
					Block = Scope[Block].parent
				end
				Status = First
			end
			local MinIdx, MaxIdx = math.huge, 0
			for _, Object in cipairs(List) do
				local Sq, Ix = Object[1], Object[2]
				while Sq ~= Status do
					Ix = Scope[Sq].idx
					Sq = Scope[Sq].parent
				end
				if Ix < MinIdx then
					MinIdx = Ix
				end
				if Ix > MaxIdx then
					MaxIdx = Ix
				end
			end
			if Value.entryUndef then
				Status = Root
				MinIdx = 1
				MaxIdx = math.huge
			end
			Value.declSeq, Value.declIdx, Value.declMax = Status, MinIdx, MaxIdx
			Place(Value, Status, MinIdx)
			Declared[#Declared + 1] = Value
		end
	end
	local Aggressive = #Declared > 120
	local Cand = {}
	for _, Value in cipairs(Order) do
		if Value.isParam then
			local List = Occ[Value]
			local MaxIdx = 0
			for _, Object in cipairs(List) do
				local Sq, Ix = Object[1], Object[2]
				while Sq ~= Root do
					Ix = Scope[Sq].idx
					Sq = Scope[Sq].parent
				end
				if Ix > MaxIdx then
					MaxIdx = Ix
				end
			end
			Value.declSeq, Value.declIdx, Value.declMax = Root, 0, MaxIdx
			Cand[#Cand + 1] = Value
		elseif Value.declSeq and not Value.loopHeader and not Value.isLoopVar then
			Cand[#Cand + 1] = Value
		end
	end
	local Groups = {}
	for _, Value in cipairs(Cand) do
		if
			Value.reg
			and Value.reg >= 0
			and not Value.captured
			and not Value.refCaptured
			and not Value.entryUndef
			and (Value.nuse > 0 or Value.isParam)
		then
			local BySeq = Groups[Value.declSeq]
			if not BySeq then
				BySeq = {}
				Groups[Value.declSeq] = BySeq
			end
			local Local = BySeq[Value.reg]
			if not Local then
				Local = {}
				BySeq[Value.reg] = Local
			end
			Local[#Local + 1] = Value
		end
	end
	local function NamesCompatible(First, Block)
		if First.debugName and Block.debugName then
			return First.debugName == Block.debugName
		end
		return true
	end
	for Seq, BySeq in cpairs(Groups) do
		for Reg, List in cpairs(BySeq) do
			ctablesort(List, function(First, Block)
				if First.declIdx ~= Block.declIdx then
					return First.declIdx < Block.declIdx
				end
				return (First.isParam and 0 or 1) < (Block.isParam and 0 or 1)
			end)
			local Base = List[1]
			for Tail = 2, #List do
				local Value = List[Tail]
				local Ok = false
				if Value.isParam then
					Ok = false
				elseif Value.declIdx > Base.declMax then
					if Base.debugName and Value.debugName then
						Ok = (Base.debugName == Value.debugName)
					else
						Ok = Aggressive and NamesCompatible(Base, Value) or (Base.isParam and false)
					end
					if Base.debugName and Value.debugName == nil and not Aggressive then
						Ok = false
					end
				elseif Value.declIdx == Base.declMax then
					local Node2 = Seq[Value.declIdx]
					Ok = Node2 ~= nil
						and Node2.n == "Stmt"
						and Node2.s.k == "def"
						and Node2.s.dvar == Value
						and NamesCompatible(Base, Value)
				end
				if Ok then
					Value.alias = Base
					local At = DeclsAt[Seq] and DeclsAt[Seq][Value.declIdx]
					if At then
						for Qi = #At, 1, -1 do
							if At[Qi] == Value then
								ctableremove(At, Qi)
							end
						end
					end
					if Value.declMax > Base.declMax then
						Base.declMax = Value.declMax
					end
				else
					Base = Value
				end
			end
		end
	end
	for _, Value in cipairs(Cand) do
		if
			not Value.alias
			and not Value.isParam
			and Value.reg
			and Value.reg >= 0
			and not Value.captured
			and not Value.refCaptured
			and not Value.entryUndef
			and Value.nuse > 0
			and Value.declSeq
		then
			local Node2 = Value.declSeq[Value.declIdx]
			local St = Node2 and Node2.n == "Stmt" and Node2.s
			if St and St.k == "def" and St.dvar == Value and St.e ~= nil then
				local Block
				EachVarRef(St.e, function(Upval)
					if Upval.reg == Value.reg and Upval ~= Value then
						Block = Upval
					end
				end)
				while Block and Block.alias do
					Block = Block.alias
				end
				if
					Block
					and Block ~= Value
					and Block.reg == Value.reg
					and Block.declSeq
					and Block.declSeq ~= Value.declSeq
					and not Block.captured
					and not Block.refCaptured
					and not Block.entryUndef
					and not Block.loopHeader
					and not Block.isLoopVar
					and (not (Block.debugName or Value.debugName) or Block.debugName == Value.debugName)
				then
					local Sq, Ix = Value.declSeq, nil
					while Sq ~= nil and Sq ~= Block.declSeq do
						Ix = Scope[Sq].idx
						Sq = Scope[Sq].parent
					end
					if Sq == Block.declSeq and Ix ~= nil and Block.declIdx < Ix then
						Value.alias = Block
						local At = DeclsAt[Value.declSeq] and DeclsAt[Value.declSeq][Value.declIdx]
						if At then
							for Qi = #At, 1, -1 do
								if At[Qi] == Value then
									ctableremove(At, Qi)
								end
							end
						end
						if Ix > Block.declMax then
							Block.declMax = Ix
						end
					end
				end
			end
		end
	end
	return DeclsAt
end

local function ExprReferencesVar(Expr, Var)
	local Found = false
	EachVarRef(Expr, function(Value)
		if Value == Var then
			Found = true
		end
	end)
	return Found
end

local Openers = { ["then"] = true, ["do"] = true, ["else"] = true, ["repeat"] = true }

local function EmitLine(Out, Ind, Text)
	if cstringbyte(Text, 1) == 40 and #Out > 0 then
		local Prev = Out[#Out]
		local LastWord = Prev:match("([%a_]+)%s*$")
		local LastChar = Prev:match("(.)%s*$")
		local IsOpener = LastWord and Openers[LastWord] and not Prev:match("[%w_]%.[%a_]+%s*$")
		if not IsOpener and LastChar ~= ";" and LastChar ~= "{" and LastChar ~= "," and not Prev:match("^%s*%-%-") then
			Out[#Out] = Prev .. ";"
		end
	end
	Out[#Out + 1] = IndentStr(Ind) .. Text
end

local PrintSeq

local function PrintStmt(Fctx, Str, DeclsHere, Out, Ind, Seq, Idx)
	local Key = Str.k
	if Key == "def" then
		local Value = Str.dvar
		local Name = NameOfVar(Fctx, Value)
		local Expr = Str.e
		if DeclsHere and DeclsHere[Value] then
			DeclsHere[Value] = nil
			if Expr.t == "Closure" then
				local Callback = ExprStr(Fctx, Expr, 0, Ind)
				EmitLine(Out, Ind, "local " .. (Callback:gsub("^function", "function " .. Name, 1)))
				return
			end
			EmitLine(Out, Ind, "local " .. Name .. " = " .. ExprStr(Fctx, Expr, 0, Ind))
		else
			if Expr.t == "Closure" and false then
			end
			EmitLine(Out, Ind, Name .. " = " .. ExprStr(Fctx, Expr, 0, Ind))
		end
	elseif Key == "mdef" then
		local Names, AllDecl = {}, true
		for Tail, Value in cipairs(Str.dvars) do
			Names[Tail] = NameOfVar(Fctx, Value)
			if not (DeclsHere and DeclsHere[Value]) then
				AllDecl = false
			end
		end
		if AllDecl then
			for _, Value in cipairs(Str.dvars) do
				DeclsHere[Value] = nil
			end
			EmitLine(Out, Ind, "local " .. ctableconcat(Names, ", ") .. " = " .. ExprStr(Fctx, Str.e, 0, Ind))
		else
			for Tail, Value in cipairs(Str.dvars) do
				if DeclsHere and DeclsHere[Value] then
					DeclsHere[Value] = nil
					EmitLine(Out, Ind, "local " .. Names[Tail])
				end
			end
			EmitLine(Out, Ind, ctableconcat(Names, ", ") .. " = " .. ExprStr(Fctx, Str.e, 0, Ind))
		end
	elseif Key == "call" then
		EmitLine(Out, Ind, ExprStr(Fctx, Str.e, 0, Ind))
	elseif Key == "set" then
		local Object = Str.o
		local Os = PrefixWrap(Object, ExprStr(Fctx, Object, Prec.atom, Ind))
		local Ks, Field = KeyStr(Fctx, Str.key, Ind)
		local Lhs = Field and (Os .. "." .. Field) or (Os .. "[" .. Ks .. "]")
		EmitLine(Out, Ind, Lhs .. " = " .. ExprStr(Fctx, Str.v, 0, Ind))
	elseif Key == "massign" then
		local Lhs = {}
		for Qi, St in cipairs(Str.stores) do
			if St.k == "set" then
				local Object = St.o
				local Os = PrefixWrap(Object, ExprStr(Fctx, Object, Prec.atom, Ind))
				local Ks, Field = KeyStr(Fctx, St.key, Ind)
				Lhs[Qi] = Field and (Os .. "." .. Field) or (Os .. "[" .. Ks .. "]")
			elseif St.k == "setg" then
				Lhs[Qi] = IsIdent(St.name) and St.name or ("_G[" .. FmtString(St.name) .. "]")
			else
				local Upval = Fctx.upvals[St.i + 1]
				Lhs[Qi] = Upval and (Upval.name or NameOfVar(Fctx, Upval)) or ("upval" .. ctostring(St.i))
			end
		end
		local Rhs = {}
		for Qi, Expr in cipairs(Str.vals) do
			Rhs[Qi] = ExprStr(Fctx, Expr, 0, Ind)
		end
		EmitLine(Out, Ind, ctableconcat(Lhs, ", ") .. " = " .. ctableconcat(Rhs, ", "))
	elseif Key == "setg" then
		local Value = Str.v
		if Value.t == "Closure" and IsIdent(Str.name) then
			local Callback = ExprStr(Fctx, Value, 0, Ind)
			EmitLine(Out, Ind, (Callback:gsub("^function", "function " .. Str.name, 1)))
		else
			EmitLine(
				Out,
				Ind,
				(IsIdent(Str.name) and Str.name or ("_G[" .. FmtString(Str.name) .. "]"))
					.. " = "
					.. ExprStr(Fctx, Value, 0, Ind)
			)
		end
	elseif Key == "setu" then
		local Upval = Fctx.upvals[Str.i + 1]
		local Nm = Upval and (Upval.name or NameOfVar(Fctx, Upval)) or ("upval" .. ctostring(Str.i))
		EmitLine(Out, Ind, Nm .. " = " .. ExprStr(Fctx, Str.v, 0, Ind))
	elseif Key == "setlist" then
		local Object = Str.o
		local Os = PrefixWrap(Object, ExprStr(Fctx, Object, Prec.atom, Ind))
		local Nv = #Str.vals
		local LastV = Str.vals[Nv]
		local Spread = LastV
			and (LastV.t == "Call" or LastV.t == "MCall" or LastV.t == "Vararg")
			and LastV.multi == true
		for Tail, Value in cipairs(Str.vals) do
			if not (Spread and Tail == Nv) then
				EmitLine(
					Out,
					Ind,
					Os .. "[" .. ctostring((Str.start or 1) + Tail - 1) .. "] = " .. ExprStr(Fctx, Value, 0, Ind)
				)
			end
		end
		if Spread then
			local Pk = UniqueName(Fctx, "packed")
			local Ix = UniqueName(Fctx, "i")
			EmitLine(Out, Ind, "do")
			EmitLine(Out, Ind + 1, "local " .. Pk .. " = table.pack(" .. ExprStr(Fctx, LastV, 0, Ind + 1) .. ")")
			EmitLine(
				Out,
				Ind + 1,
				"for "
					.. Ix
					.. " = 1, "
					.. Pk
					.. ".n do "
					.. Os
					.. "["
					.. ctostring((Str.start or 1) + Nv - 1)
					.. " + "
					.. Ix
					.. " - 1] = "
					.. Pk
					.. "["
					.. Ix
					.. "] end"
			)
			EmitLine(Out, Ind, "end")
		end
	elseif Key == "eval" then
		EmitLine(Out, Ind, "local _ = " .. ExprStr(Fctx, Str.e, 0, Ind))
	elseif Key == "ncdef" then
		local Fnv, Sv = NameOfVar(Fctx, Str.fvar), NameOfVar(Fctx, Str.svar)
		EmitLine(Out, Ind, "local " .. Sv .. " = " .. ExprStr(Fctx, Str.o, 0, Ind))
		EmitLine(Out, Ind, "local " .. Fnv .. " = " .. Sv .. "[" .. FmtString(Str.name) .. "] --[[namecall]]")
		if DeclsHere then
			DeclsHere[Str.fvar] = nil
			DeclsHere[Str.svar] = nil
		end
	elseif Key == "close" or Key == "fgprep" then
	end
end

local function CanDeMorgan(Expr)
	local Tag = Expr.t
	if Tag == "Cmp" then
		return Expr.op == "==" or Expr.op == "~="
	elseif Tag == "Not" then
		return true
	elseif Tag == "And" or Tag == "Or" then
		return CanDeMorgan(Expr.a) and CanDeMorgan(Expr.b)
	end
	return false
end

local function NegateCond(Expr)
	local Tag = Expr.t
	if Tag == "Not" then
		return Expr.a
	elseif Tag == "Cmp" then
		if Expr.op == "==" then
			return { t = "Cmp", op = "~=", a = Expr.a, b = Expr.b }
		elseif Expr.op == "~=" then
			return { t = "Cmp", op = "==", a = Expr.a, b = Expr.b }
		end
	elseif Tag == "And" then
		return { t = "Or", a = NegateCond(Expr.a), b = NegateCond(Expr.b) }
	elseif Tag == "Or" then
		return { t = "And", a = NegateCond(Expr.a), b = NegateCond(Expr.b) }
	end
	return { t = "Not", a = Expr }
end

local function SimplifyCond(Expr)
	local Tag = Expr.t
	if Tag == "Not" then
		local Inner = Expr.a
		local It = Inner.t
		if It == "Not" then
			return SimplifyCond(Inner.a)
		elseif It == "Cmp" and (Inner.op == "==" or Inner.op == "~=") then
			return NegateCond(Inner)
		elseif (It == "And" or It == "Or") and CanDeMorgan(Inner) then
			return NegateCond(Inner)
		end
		return Expr
	elseif Tag == "And" or Tag == "Or" then
		local Sa = SimplifyCond(Expr.a)
		local Sb = SimplifyCond(Expr.b)
		if Sa ~= Expr.a or Sb ~= Expr.b then
			return { t = Tag, a = Sa, b = Sb }
		end
	end
	return Expr
end

local function CondStr(Fctx, Item, Ind)
	local Simplified = SimplifyCond(Item)
	return ExprStr(Fctx, Simplified, Simplified.t == "IfElse" and 1 or 0, Ind)
end

local function IsNilDeclStmt(Seq, ByIdx, Pos)
	local Node = Seq[Pos]
	if Node.n == "Stmt" then
		local Str = Node.s
		if Str.k == "def" and Str.e.t == "K" and Str.e.kind == "nil" then
			local Decls = ByIdx and ByIdx[Pos]
			if Decls and #Decls == 1 and Decls[1] == Str.dvar then
				return Str.dvar
			end
		end
	end
	return nil
end

function PrintSeq(Fctx, Seq, DeclsAt, Out, Ind, IsRoot)
	local ByIdx = DeclsAt[Seq]
	local NNodes = #Seq
	if IsRoot and NNodes > 0 and Seq[NNodes].n == "Ret" and #Seq[NNodes].vals == 0 then
		NNodes = NNodes - 1
	end
	local Index = 1
	while Index <= NNodes do
		local NilVar = IsNilDeclStmt(Seq, ByIdx, Index)
		if NilVar and Index < NNodes and IsNilDeclStmt(Seq, ByIdx, Index + 1) then
			local Names = { NameOfVar(Fctx, NilVar) }
			local NextIdx = Index + 1
			while NextIdx <= NNodes do
				local NextVar = IsNilDeclStmt(Seq, ByIdx, NextIdx)
				if not NextVar then
					break
				end
				Names[#Names + 1] = NameOfVar(Fctx, NextVar)
				NextIdx = NextIdx + 1
			end
			EmitLine(Out, Ind, "local " .. ctableconcat(Names, ", "))
			Index = NextIdx
			continue
		end
		local Node = Seq[Index]
		local DeclsHere
		if ByIdx and ByIdx[Index] then
			DeclsHere = {}
			for _, Value in cipairs(ByIdx[Index]) do
				DeclsHere[Value] = true
			end
			local InlineOK = false
			if Node.n == "Stmt" then
				local Str = Node.s
				if Str.k == "def" then
					InlineOK = true
					local Value = Str.dvar
					if DeclsHere[Value] and Str.e.t ~= "Closure" and ExprReferencesVar(Str.e, Value) then
						DeclsHere[Value] = nil
						EmitLine(Out, Ind, "local " .. NameOfVar(Fctx, Value))
					end
				elseif Str.k == "mdef" or Str.k == "ncdef" then
					InlineOK = true
				end
			end
			if not InlineOK then
				local Names = {}
				for _, Value in cipairs(ByIdx[Index]) do
					Names[#Names + 1] = NameOfVar(Fctx, Value)
				end
				if #Names > 0 then
					EmitLine(Out, Ind, "local " .. ctableconcat(Names, ", "))
				end
				DeclsHere = nil
			else
				local Str = Node.s
				local ExtraNames = nil
				for _, Value in cipairs(ByIdx[Index]) do
					local Mine = (Str.k == "def" and Str.dvar == Value)
					if Str.k == "mdef" then
						for _, Dv in cipairs(Str.dvars) do
							if Dv == Value then
								Mine = true
							end
						end
					end
					if Str.k == "ncdef" and (Str.fvar == Value or Str.svar == Value) then
						Mine = true
					end
					if not Mine and DeclsHere[Value] then
						DeclsHere[Value] = nil
						if not ExtraNames then
							ExtraNames = { NameOfVar(Fctx, Value) }
						else
							ExtraNames[#ExtraNames + 1] = NameOfVar(Fctx, Value)
						end
					end
				end
				if ExtraNames then
					EmitLine(Out, Ind, "local " .. ctableconcat(ExtraNames, ", "))
				end
			end
		end
		local Count = Node.n
		if Count == "Stmt" then
			PrintStmt(Fctx, Node.s, DeclsHere, Out, Ind, Seq, Index)
		elseif Count == "If" then
			local Chain = Node
			EmitLine(Out, Ind, "if " .. CondStr(Fctx, Chain.c, Ind) .. " then")
			while true do
				PrintSeq(Fctx, Chain.a, DeclsAt, Out, Ind + 1, false)
				local Block = Chain.b
				if #Block == 0 then
					break
				end
				if #Block == 1 and Block[1].n == "If" and not (DeclsAt[Block] and DeclsAt[Block][1]) then
					Chain = Block[1]
					EmitLine(Out, Ind, "elseif " .. CondStr(Fctx, Chain.c, Ind) .. " then")
				else
					EmitLine(Out, Ind, "else")
					PrintSeq(Fctx, Block, DeclsAt, Out, Ind + 1, false)
					break
				end
			end
			EmitLine(Out, Ind, "end")
		elseif Count == "While" then
			EmitLine(Out, Ind, "while " .. CondStr(Fctx, Node.c, Ind) .. " do")
			PrintSeq(Fctx, Node.body, DeclsAt, Out, Ind + 1, false)
			EmitLine(Out, Ind, "end")
		elseif Count == "LoopT" then
			EmitLine(Out, Ind, "while true do")
			PrintSeq(Fctx, Node.body, DeclsAt, Out, Ind + 1, false)
			EmitLine(Out, Ind, "end")
		elseif Count == "Repeat" then
			EmitLine(Out, Ind, "repeat")
			PrintSeq(Fctx, Node.body, DeclsAt, Out, Ind + 1, false)
			EmitLine(Out, Ind, "until " .. CondStr(Fctx, Node.c, Ind))
		elseif Count == "DoBlock" then
			if Node.unsafe then
				EmitLine(
					Out,
					Ind,
					"-- [decompiler] unstructured control flow below (block " .. ctostring(Node.label) .. ")"
				)
			end
			EmitLine(Out, Ind, "repeat")
			PrintSeq(Fctx, Node.body, DeclsAt, Out, Ind + 1, false)
			EmitLine(Out, Ind, "until true")
		elseif Count == "ForN" then
			local Ops = Node.prep.ops
			local Value = Node.prep.var
			local Name = AssignName(Fctx, Value, "i")
			local Head = "for "
				.. Name
				.. " = "
				.. ExprStr(Fctx, Ops[3], 0, Ind)
				.. ", "
				.. ExprStr(Fctx, Ops[1], 0, Ind)
			local StepE = Ops[2]
			if not (StepE.t == "K" and StepE.kind == "num" and StepE.v == 1) then
				Head = Head .. ", " .. ExprStr(Fctx, StepE, 0, Ind)
			end
			EmitLine(Out, Ind, Head .. " do")
			PrintSeq(Fctx, Node.body, DeclsAt, Out, Ind + 1, false)
			EmitLine(Out, Ind, "end")
		elseif Count == "ForG" then
			local Names = {}
			for Tail, Value in cipairs(Node.c.vars) do
				Names[Tail] = AssignName(Fctx, Value, Tail == 1 and "key" or "value")
			end
			local Lst = {}
			for Tail, Expr in cipairs(Node.explist) do
				Lst[Tail] = ExprStr(Fctx, Expr, 0, Ind)
			end
			EmitLine(Out, Ind, "for " .. ctableconcat(Names, ", ") .. " in " .. ctableconcat(Lst, ", ") .. " do")
			PrintSeq(Fctx, Node.body, DeclsAt, Out, Ind + 1, false)
			EmitLine(Out, Ind, "end")
		elseif Count == "Ret" then
			if #Node.vals == 0 then
				EmitLine(Out, Ind, "return")
			else
				EmitLine(Out, Ind, "return " .. ListStr(Fctx, Node.vals, Ind))
			end
		elseif Count == "Break" then
			EmitLine(Out, Ind, "break")
		elseif Count == "Continue" then
			EmitLine(Out, Ind, "continue")
		elseif Count == "Br" then
			EmitLine(Out, Ind, "-- [decompiler] unstructured jump to the end of block " .. ctostring(Node.label))
			EmitLine(Out, Ind, 'error("decompiler: unstructured control flow")')
		elseif Count == "Unsup" then
			EmitLine(Out, Ind, "-- [decompiler] " .. Node.text)
			EmitLine(Out, Ind, 'error("decompiler: ' .. Node.text .. '")')
		elseif Count == "Block" then
			EmitLine(Out, Ind, "do -- block " .. ctostring(Node.label))
			PrintSeq(Fctx, Node.body, DeclsAt, Out, Ind + 1, false)
			EmitLine(Out, Ind, "end")
		end
		Index = Index + 1
	end
end

local function StripFnTailReturn(Seq)
	local Last = Seq[#Seq]
	if not Last then
		return
	end
	if Last.n == "Ret" and #Last.vals == 0 then
		Seq[#Seq] = nil
	elseif Last.n == "If" then
		StripFnTailReturn(Last.a)
		StripFnTailReturn(Last.b)
	end
end

local function CountVarOccs(Seq, Counts)
	local function Bump(Value)
		Counts[Value] = (Counts[Value] or 0) + 1
	end
	local function Entry(Expr)
		if Expr.t == "R" then
			if Expr.var then
				Bump(Expr.var)
			end
			return
		end
		ForEachChild2(Expr, Entry)
	end
	local function Walk(Str)
		for _, Node in cipairs(Str) do
			local Key = Node.n
			if Key == "Stmt" then
				ForEachStmtExpr(Node.s, Entry)
				if Node.s.dvar then
					Bump(Node.s.dvar)
				end
				if Node.s.dvars then
					for _, Value in cipairs(Node.s.dvars) do
						Bump(Value)
					end
				end
			elseif Key == "If" then
				Entry(Node.c)
				Walk(Node.a)
				Walk(Node.b)
			elseif Key == "While" or Key == "Repeat" then
				Entry(Node.c)
				Walk(Node.body)
			elseif Key == "ForN" then
				for _, Op in cipairs(Node.prep.ops) do
					Entry(Op)
				end
				Walk(Node.body)
			elseif Key == "ForG" then
				for _, Expr in cipairs(Node.explist) do
					Entry(Expr)
				end
				Walk(Node.body)
			elseif Key == "Ret" then
				for _, Expr in cipairs(Node.vals) do
					Entry(Expr)
				end
			elseif Node.body then
				Walk(Node.body)
			end
		end
	end
	Walk(Seq)
end

local function FixEscapingLoopVars(Root)
	local Total
	local function Visit(Seq)
		for _, Node in cipairs(Seq) do
			if Node.n == "ForN" or Node.n == "ForG" then
				if not Total then
					Total = {}
					CountVarOccs(Root, Total)
				end
				local Vars = (Node.n == "ForN") and { Node.prep.var } or Node.c.vars
				local Inside = {}
				CountVarOccs(Node.body, Inside)
				for Tail, Value in cipairs(Vars) do
					local Inn = Inside[Value] or 0
					local Tot = Total[Value] or 0
					if Tot > Inn then
						local Hash = {
							id = -1,
							reg = -1,
							nuse = cmathmax(1, Inn),
							defList = {},
							isLoopVar = true,
							debugName = Value.debugName,
						}
						if Node.n == "ForN" then
							Node.prep.var = Hash
						else
							Node.c.vars[Tail] = Hash
						end
						Value.isLoopVar = nil
						Value.loopHeader = nil
						ctableinsert(Node.body, 1, {
							n = "Stmt",
							s = {
								k = "def",
								dst = -1,
								e = { t = "R", r = -1, var = Hash },
								dvar = Value,
								synthetic = true,
							},
						})
						Inside[Value] = Inn + 1
						Total[Value] = Tot + 1
					end
				end
			end
			if Node.n == "If" then
				Visit(Node.a)
				Visit(Node.b)
			elseif Node.body then
				Visit(Node.body)
			end
		end
	end
	Visit(Root)
end

local function ConstKeyFor(Expr)
	if Expr.t ~= "K" then
		return nil
	end
	local Kind = Expr.kind
	if Kind == "num" then
		local Val = Expr.v
		if Val ~= Val then
			return nil
		end
		if Val == 0 and 1 / Val < 0 then
			return "n:-0"
		end
		return "n:" .. ctostring(Val)
	elseif Kind == "int" then
		return "i:" .. ctostring(Expr.v)
	elseif Kind == "str" then
		return "s:" .. Expr.v
	elseif Kind == "bool" then
		return Expr.v and "b:1" or "b:0"
	elseif Kind == "nil" then
		return "nil"
	end
	return nil
end

local function DedupReadOnlyConstants(Root)
	local DedupCount = 0
	local function Visit(Seq, ParentEnv)
		local Env = nil
		local Write = 0
		local Count = #Seq
		for Index = 1, Count do
			local Node = Seq[Index]
			local Drop = false
			if Node.n == "Stmt" then
				local Str = Node.s
				if Str.k == "def" then
					local Value = Str.dvar
					if
						Value
						and #Value.defList == 1
						and not Value.refCaptured
						and not Value.isParam
						and not Value.isLoopVar
						and not Value.entryUndef
						and not Value.debugName
					then
						local Key = ConstKeyFor(Str.e)
						if Key then
							local Canon = (Env and Env[Key]) or (ParentEnv and ParentEnv[Key])
							if Canon then
								Value.alias = Canon
								Canon.nuse = Canon.nuse + Value.nuse
								Value.nuse = 0
								DedupCount = DedupCount + 1
								Drop = true
							else
								if not Env then
									Env = ParentEnv and setmetatable({}, { __index = ParentEnv }) or {}
								end
								Env[Key] = Value
							end
						end
					end
				end
			elseif Node.n == "If" then
				local ChildEnv = Env or ParentEnv
				Visit(Node.a, ChildEnv)
				Visit(Node.b, ChildEnv)
			elseif Node.body then
				Visit(Node.body, Env or ParentEnv)
			end
			if not Drop then
				Write = Write + 1
				if Write ~= Index then
					Seq[Write] = Node
				end
			end
		end
		for Clear = Write + 1, Count do
			Seq[Clear] = nil
		end
	end
	Visit(Root, nil)
	if DedupCount == 0 then
		return
	end
	local function RewriteExpr(Expr)
		if Expr.t == "R" then
			local Value = Expr.var
			if Value and Value.alias then
				while Value.alias do
					Value = Value.alias
				end
				Expr.var = Value
			end
			return
		end
		ForEachChild2(Expr, RewriteExpr)
	end
	local function RewriteSeq(Seq)
		for Index = 1, #Seq do
			local Node = Seq[Index]
			local Kind = Node.n
			if Kind == "Stmt" then
				ForEachStmtExpr(Node.s, RewriteExpr)
			elseif Kind == "If" then
				RewriteExpr(Node.c)
				RewriteSeq(Node.a)
				RewriteSeq(Node.b)
			elseif Kind == "While" or Kind == "Repeat" then
				RewriteExpr(Node.c)
				RewriteSeq(Node.body)
			elseif Kind == "LoopT" or Kind == "DoBlock" or Kind == "Block" then
				RewriteSeq(Node.body)
			elseif Kind == "ForN" then
				for _, Op in cipairs(Node.prep.ops) do
					RewriteExpr(Op)
				end
				RewriteSeq(Node.body)
			elseif Kind == "ForG" then
				for _, Expr in cipairs(Node.explist) do
					RewriteExpr(Expr)
				end
				RewriteSeq(Node.body)
			elseif Kind == "Ret" then
				for _, Expr in cipairs(Node.vals) do
					RewriteExpr(Expr)
				end
			end
		end
	end
	RewriteSeq(Root)
end

local function AnalyzeProto(Proto, Data2)
	local Cfg = Lift(Proto, Data2)
	Cur.refOpen = Cfg.refOpen
	SimplifyCFG(Cfg)
	FoldMultiAssign(Cfg, Proto)
	local Webs2 = BuildWebs(Cfg, Proto)
	local Info = AnalyzeCFG(Cfg)
	local Tree = BuildTree(Cfg, Info)
	Tree = LowerTree(Tree)
	StripFnTailReturn(Tree)
	Tree = NormalizeFix(Tree)
	FixEscapingLoopVars(Tree)
	for _, Value in cipairs(Webs2.vars) do
		for _, Data in cipairs(Value.defList) do
			local Pc = Data.pc
			if Data.entry and Data.param then
				Pc = 0
			end
			local Nm = DebugNameFor(Proto, Value.reg, Pc)
			if Nm then
				Value.debugName = Nm
				break
			end
		end
	end
	DedupReadOnlyConstants(Tree)
	for _, Value in cipairs(Webs2.vars) do
		if not Value.debugName and not Value.isParam and not Value.alias then
			local Ds = Value.defStmt
			if Ds and Ds.e then
				if Ds.k == "def" then
					if Ds.e.t == "Closure" and Ds.e.proto and IsIdent(Ds.e.proto.Source or "") then
						Value.inferredName = Ds.e.proto.Source
						Value.inferredNameOriginal = true
					elseif Value.nuse > 0 or Value.refCaptured then
						Value.inferredName = InferredNameFor(Ds.e)
					end
				elseif Ds.k == "mdef" and (Value.nuse > 0 or Value.refCaptured) then
					local Func = Ds.e.t == "Call" and Ds.e.f
					if
						Func
						and Func.t == "G"
						and (Func.name == "pcall" or Func.name == "xpcall")
						and Ds.dvars
						and Ds.dvars[1] == Value
					then
						Value.inferredName = "success"
					else
						Value.inferredName = "result"
					end
				end
			end
		end
	end
	return { cfg = Cfg, webs = Webs2, tree = Tree }
end

local function ParamList(Fctx, An, IsVararg)
	local Names = {}
	for Index, Value in cipairs(An.webs.paramVars) do
		Value.isParam = true
		Names[Index] = AssignName(Fctx, Value, "p")
	end
	if IsVararg then
		Names[#Names + 1] = "..."
	end
	return ctableconcat(Names, ", ")
end

local function FallbackBody(Proto, Err, Out, Ind)
	EmitLine(Out, Ind, "-- [decompiler] failed on this function: " .. ctostring(Err):gsub("\n", " "))
	for _, I in cipairs(Proto.Instructions or BuildInstructionRecords(Proto)) do
		EmitLine(
			Out,
			Ind,
			cstringformat(
				"-- %04d %s %s %s %s",
				I.Pc or 0,
				ctostring(I.Name),
				ctostring(I.A),
				ctostring(I.B),
				ctostring(I.C)
			)
		)
	end
end

function PrintFunctionBody(Fctx, Closure, Ind)
	local Proto = Closure.proto
	if not Proto then
		return "function() end --[[missing proto]]"
	end
	local Ups = {}
	for Index, Cap in cipairs(Closure.caps) do
		if Cap.mode == "up" then
			Ups[Index] = Fctx.upvals[Cap.idx + 1]
		else
			Ups[Index] = Cap.node.var
		end
	end
	for _, Cap in cipairs(Closure.caps) do
		if Cap.node and Cap.node.var then
			NameOfVar(Fctx, Cap.node.var)
		end
	end
	local Child = NewFuncCtx(Fctx.script, Proto, Fctx, Ups)
	local Ok, HeadOrErr, BodyLines = Protect(function()
		local An = AnalyzeProto(Proto, Fctx.script.data)
		local DeclsAt = PlanDeclarations(An.tree, An.webs.paramVars)
		local Head = ParamList(Child, An, Proto.IsVarArg)
		local Out = {}
		PrintSeq(Child, An.tree, DeclsAt, Out, Ind + 1, true)
		return Head, Out
	end)
	if Ok then
		if #BodyLines == 0 then
			return "function(" .. HeadOrErr .. ") end"
		end
		return "function(" .. HeadOrErr .. ")\n" .. ctableconcat(BodyLines, "\n") .. "\n" .. IndentStr(Ind) .. "end"
	end
	local Out = {}
	FallbackBody(Proto, HeadOrErr, Out, Ind + 1)
	return "function(...)\n" .. ctableconcat(Out, "\n") .. "\n" .. IndentStr(Ind) .. "end"
end

return {
	AnalyzeProto = AnalyzeProto,
	FallbackBody = FallbackBody,
	NewFuncCtx = NewFuncCtx,
	ParamList = ParamList,
	PlanDeclarations = PlanDeclarations,
	PrintSeq = PrintSeq,
	Protect = Protect,
}
end)()

modules["DecompileCore"] = (function()
local Ir = modules["Ir"]
local Printer = modules["Printer"]

local IdentCache = Ir.IdentCache
local IsIdent = Ir.IsIdent
local AnalyzeProto = Printer.AnalyzeProto
local FallbackBody = Printer.FallbackBody
local NewFuncCtx = Printer.NewFuncCtx
local ParamList = Printer.ParamList
local PlanDeclarations = Printer.PlanDeclarations
local PrintSeq = Printer.PrintSeq
local Protect = Printer.Protect

local function CollectGlobals(Data)
	local Set = {}
	for _, Pos in cipairs(Data.Protos) do
		local Constant = Pos.Constants
		local OpNames, OpAux = Pos.OpNames, Pos.OpAux
		for Index = 1, Pos.OpCount do
			local Op = OpNames[Index]
			if Op == "GETGLOBAL" or Op == "SETGLOBAL" then
				local Kv = Constant[(OpAux[Index] or 0) + 1]
				if Kv and ctype(Kv.Value) == "string" then
					Set[Kv.Value] = true
				end
			elseif Op == "GETIMPORT" then
				local Id = OpAux[Index] or 0
				local Idx = cbit32band(cbit32rshift(Id, 20), 1023)
				local Kv = Constant[Idx + 1]
				if Kv and ctype(Kv.Value) == "string" then
					Set[Kv.Value] = true
				end
			end
		end
	end
	return Set
end

local function CollectReservedNames(Data)
	local Set = {}
	for _, Pos in cipairs(Data.Protos) do
		local Raw = Pos.RawProto
		if Raw then
			for _, LocalInfo in cipairs(Raw.Locals or {}) do
				if IsIdent(LocalInfo.Name) then
					Set[LocalInfo.Name] = true
				end
			end
			for _, Name in cipairs(Raw.UpvalNames or {}) do
				if IsIdent(Name) then
					Set[Name] = true
				end
			end
			if IsIdent(Raw.Source or "") then
				Set[Raw.Source] = true
			end
		end
	end
	return Set
end

local function DecompileChunk(Data)
	IdentCache = {}
	local Script = {
		data = Data,
		counter = 0,
		globals = CollectGlobals(Data),
		reserved = CollectReservedNames(Data),
	}
	local Main = Data.MainProto
	local Fctx = NewFuncCtx(Script, Main, nil, {})
	local Ok, Res = Protect(function()
		local An = AnalyzeProto(Main, Data)
		local DeclsAt = PlanDeclarations(An.tree, An.webs.paramVars)
		ParamList(Fctx, An, Main.IsVarArg)
		local Out = {}
		PrintSeq(Fctx, An.tree, DeclsAt, Out, 0, true)
		return ctableconcat(Out, "\n")
	end)
	if Ok then
		return Res
	end
	local Out = {}
	FallbackBody(Main, Res, Out, 0)
	return ctableconcat(Out, "\n")
end

return {
	DecompileChunk = DecompileChunk,
}
end)()

local Strings = modules["Strings"]
local Opcodes = modules["Opcodes"]
local Builtins = modules["Builtins"]
local Constants = modules["Constants"]
local BytecodeUpdater = modules["BytecodeUpdater"]
local OpcodeMaps = modules["OpcodeMaps"]
local OpcodeHandlers = modules["OpcodeHandlers"]
local Disassembler = modules["Disassembler"]
local OpIds = modules["OpIds"]
local Deserializer = modules["Deserializer"]
local NativeInfo = modules["NativeInfo"]
local OptimizationInfo = modules["OptimizationInfo"]
local Disassembly = modules["Disassembly"]
local Assembler = modules["Assembler"]
local Lexer = modules["Lexer"]
local Parser = modules["Parser"]
local Builder = modules["Builder"]
local CompilerConstants = modules["CompilerConstants"]
local AstUtils = modules["AstUtils"]
local CompilerBase = modules["CompilerBase"]
local Analysis = modules["Analysis"]
local ConstantFolding = modules["ConstantFolding"]
local CostModel = modules["CostModel"]
local Registers = modules["Registers"]
local Expressions = modules["Expressions"]
local Statements = modules["Statements"]
local CompilerEntry = modules["CompilerEntry"]
local Ir = modules["Ir"]
local Lifter = modules["Lifter"]
local Liveness = modules["Liveness"]
local Debug = modules["Debug"]
local Inliner = modules["Inliner"]
local Simplifier = modules["Simplifier"]
local Webs = modules["Webs"]
local Structurer = modules["Structurer"]
local DebugNames = modules["DebugNames"]
local MultiAssign = modules["MultiAssign"]
local Printer = modules["Printer"]
local DecompileCore = modules["DecompileCore"]

local DecompileChunk = DecompileCore.DecompileChunk
local DisassembleCore = Disassembly.DisassembleCore

local function ChooseOptimizeDirective(Info, Mode)
	if not Info or not Info.InferenceAvailable or Info.Conflict or Mode == "never" then
		return nil
	end
	if Info.Directive then
		return Info.Directive
	end
	if Mode == "always" then
		return "--!optimize " .. ctostring(Info.DefaultOptimizationLevel or 2)
	end
	if Mode == "best" then
		return Info.GuessDirective
	end
	return nil
end

local function FormatOptimizationLines(Info, EmittedDirective)
	if not Info or not Info.InferenceAvailable then
		return { "  --!optimize: unknown (no instruction stream to inspect)" }
	end
	local Default = Info.DefaultOptimizationLevel or 2
	local Lines = {}
	if Info.Conflict then
		Lines[1] = "  --!optimize: conflicting evidence (proven minimum "
			.. ctostring(Info.MinimumOptimizationLevel)
			.. ", proven maximum "
			.. ctostring(Info.MaximumOptimizationLevel)
			.. "); the bytecode may be mixed or from an unrecognized compiler"
	elseif Info.ExactOptimizationLevel ~= nil and Info.ExactOptimizationLevel ~= Default then
		local Suffix
		if EmittedDirective then
			Suffix = "; emitted above as the executable directive " .. EmittedDirective
		elseif Info.Directive then
			Suffix = "; add " .. Info.Directive .. " to reproduce it (not emitted with the current option)"
		else
			Suffix = ""
		end
		Lines[1] = "  --!optimize: exactly level "
			.. ctostring(Info.ExactOptimizationLevel)
			.. " (proven below the default level "
			.. ctostring(Default)
			.. ")"
			.. Suffix
	else
		local Guess = Info.ExactOptimizationLevel or Info.BestGuessOptimizationLevel
		if Guess == nil or Guess == Default then
			Lines[1] = "  --!optimize: level "
				.. ctostring(Default)
				.. " (default; nothing in the bytecode proves a lower level)"
			if EmittedDirective then
				Lines[1] = Lines[1] .. "; stated above as " .. EmittedDirective
			end
		else
			local Parts = {}
			if Info.MaximumOptimizationLevel then
				Parts[#Parts + 1] = "not level "
					.. ctostring(Default)
					.. " (maximum level "
					.. ctostring(Info.MaximumOptimizationLevel)
					.. " proven)"
			else
				Parts[#Parts + 1] = "level " .. ctostring(Default) .. " by default"
			end
			local Text = "best guess level "
				.. ctostring(Guess)
				.. " ("
				.. ctostring(Info.Confidence)
				.. " confidence; not proven)"
			if EmittedDirective then
				Text = Text .. "; emitted above as " .. EmittedDirective
			end
			Parts[#Parts + 1] = Text
			Lines[1] = "  --!optimize: " .. ctableconcat(Parts, "; ")
		end
	end
	for _, Reason in cipairs(Info.Reasons or {}) do
		if Reason.Strength == "note" then
			Lines[#Lines + 1] = "    note: " .. Reason.Text
		else
			Lines[#Lines + 1] = "    " .. Reason.Strength .. " " .. Reason.Constraint .. ": " .. Reason.Text
		end
	end
	return Lines
end

local function FormatDirectiveMetadata(NativeInfo2, OptimizationInfo2, EmittedDirective)
	local Lines = { "--[[ Decompiled directive metadata (this block is explanatory, not executable directives):" }
	if NativeInfo2 and NativeInfo2.FlagsAvailable then
		Lines[#Lines + 1] = NativeInfo2.IsNativeModule and "  --!native: confirmed by the main-prototype flag"
			or "  --!native: not marked in the main-prototype flag"
		if #NativeInfo2.NativeFunctionProtoIndices > 0 then
			local Indices = ctablecreate(#NativeInfo2.NativeFunctionProtoIndices)
			for Index, ProtoIndex in cipairs(NativeInfo2.NativeFunctionProtoIndices) do
				Indices[Index] = ctostring(ProtoIndex)
			end
			Lines[#Lines + 1] = "  @native: native-function flags on zero-based proto indices "
				.. ctableconcat(Indices, ", ")
			if #NativeInfo2.NativeFunctionProtoNames > 0 then
				local Names = ctablecreate(#NativeInfo2.NativeFunctionProtoNames)
				for Index, Entry in cipairs(NativeInfo2.NativeFunctionProtoNames) do
					Names[Index] = ctostring(Entry.ProtoIndex) .. "=" .. Entry.FunctionName
					if Entry.NameSource == "fallback" then
						Names[Index] = Names[Index] .. " (fallback name)"
					end
				end
				Lines[#Lines + 1] = "  @native: reconstructed names by zero-based proto index "
					.. ctableconcat(Names, ", ")
			end
		elseif NativeInfo2.HasNativeFunction then
			Lines[#Lines + 1] = "  @native: indicated by module metadata; individual proto indices unavailable"
		else
			Lines[#Lines + 1] = "  @native: no native-function flags detected"
		end
		if #NativeInfo2.NativeColdProtoIndices > 0 then
			local Indices = ctablecreate(#NativeInfo2.NativeColdProtoIndices)
			for Index, ProtoIndex in cipairs(NativeInfo2.NativeColdProtoIndices) do
				Indices[Index] = ctostring(ProtoIndex)
			end
			Lines[#Lines + 1] = "  native-cold proto indices: " .. ctableconcat(Indices, ", ")
		else
			Lines[#Lines + 1] = "  native-cold proto indices: none detected"
		end
		if #NativeInfo2.InlinableProtoIndices > 0 then
			local Indices = ctablecreate(#NativeInfo2.InlinableProtoIndices)
			for Index, ProtoIndex in cipairs(NativeInfo2.InlinableProtoIndices) do
				Indices[Index] = ctostring(ProtoIndex)
			end
			Lines[#Lines + 1] = "  inlinable proto flags (not native): zero-based indices "
				.. ctableconcat(Indices, ", ")
		end
	else
		Lines[#Lines + 1] = "  --!native: unknown (native flags are unavailable for this bytecode)"
		Lines[#Lines + 1] = "  @native: unknown (native flags are unavailable for this bytecode)"
		Lines[#Lines + 1] = "  native-cold proto indices: unknown"
	end
	for _, Line in cipairs(FormatOptimizationLines(OptimizationInfo2, EmittedDirective)) do
		Lines[#Lines + 1] = Line
	end
	Lines[#Lines + 1] = "  --!nolint: unknown (lint directives are not serialized in bytecode)"
	Lines[#Lines + 1] =
		"  --!strict/--!nonstrict/--!nocheck: unknown (the original analysis mode is not serialized in bytecode)"
	Lines[#Lines + 1] = "]]"
	return ctableconcat(Lines, "\n")
end

local function PrependDirectiveMetadata(Source, NativeInfo2, OptimizationInfo2, Mode)
	local Directive = ChooseOptimizeDirective(OptimizationInfo2, Mode)
	local Header = FormatDirectiveMetadata(NativeInfo2, OptimizationInfo2, Directive)
	if Directive then
		Header = Directive .. "\n" .. Header
	end
	if NativeInfo2 and NativeInfo2.IsNativeModule then
		Header = "--!native\n" .. Header
	end
	return Header .. "\n\n" .. Source
end

function Disassembler.BytecodeToLuau(LuauBytecode, AppendRawBytecode, Options)
	assert(ctype(LuauBytecode) == "string", "Disassembler.BytecodeToLuau: expected string, got " .. ctype(LuauBytecode))
	AppendRawBytecode = AppendRawBytecode == true
	local OptimizeMode = "exact"
	if ctype(Options) == "table" and Options.OptimizeDirective ~= nil then
		OptimizeMode = Options.OptimizeDirective
		assert(
			OptimizeMode == "exact" or OptimizeMode == "always" or OptimizeMode == "best" or OptimizeMode == "never",
			"Disassembler.BytecodeToLuau: Options.OptimizeDirective must be exact, always, best or never"
		)
	end

	local Ok, Data = pcall(DisassembleCore, LuauBytecode, false, true)
	if not Ok then
		error("BytecodeToLuau: " .. ctostring(Data))
	end

	local Ok2, Decompiled = pcall(DecompileChunk, Data)
	if not Ok2 then
		return PrependDirectiveMetadata(
			"-- decompilation error: " .. ctostring(Decompiled),
			Data.NativeInfo,
			Data.OptimizationInfo,
			OptimizeMode
		)
	end

	Decompiled = PrependDirectiveMetadata(Decompiled, Data.NativeInfo, Data.OptimizationInfo, OptimizeMode)

	if not AppendRawBytecode then
		return Decompiled
	end

	local RawDisasm = "-- (appendRawBytecode failed)"
	local Ok3, DisasmResult = pcall(function()
		return Disassembler.FancyDisassemble(LuauBytecode, true, false)
	end)
	if Ok3 and ctype(DisasmResult) == "string" then
		RawDisasm = DisasmResult
	elseif not Ok3 then
		RawDisasm = "-- (appendRawBytecode error: " .. ctostring(DisasmResult) .. ")"
	end

	local DisasmLines = {}
	DisasmLines[1] = "\n\n--[[\nRAW BYTECODE DISASSEMBLY\n"
	for Line in (RawDisasm .. "\n"):gmatch("([^\n]*)\n") do
		DisasmLines[#DisasmLines + 1] = Line
	end
	DisasmLines[#DisasmLines + 1] = "END DISASSEMBLY\n]]"

	return Decompiled .. ctableconcat(DisasmLines, "\n")
end

function Disassembler.LuauToMCB(Source, Options)
	assert(ctype(Source) == "string", "Disassembler.LuauToMCB: expected string, got " .. ctype(Source))

	local Bytecode = Disassembler.LuauToBytecode(Source, Options)
	return Disassembler.Assemble(Bytecode)
end

function Disassembler.MCBToLuau(MachineBytecode, AppendRawBytecode, Options)
	assert(ctype(MachineBytecode) == "string", "Disassembler.MCBToLuau: expected string, got " .. ctype(MachineBytecode))

	local Bytecode = Disassembler.Decode(MachineBytecode)
	return Disassembler.BytecodeToLuau(Bytecode, AppendRawBytecode, Options)
end

return Disassembler
