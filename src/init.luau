--!nonstrict
----- Typedef -----
local Typedef = require("@self/Typedef")

type SignalLike<T...> = Typedef.SignalLike<T...>
type Cleanable = Typedef.Cleanable
type Constructable<T, A...> = Typedef.Constructable<T, A...>

export type CleanerObject = Typedef.CleanerObject
type CleanerInternal = Typedef.CleanerInternal
type CleanerClass = Typedef.CleanerClass

----- dependencies -----
local go = require("./roblox_packages/go")

----- CONFIG & varaiables -----
local signalWarned = false

local DEFAULT_CLEAN_UP_METHODS = table.freeze({
	"Destroy",
	"Disconnect",
	"Close",
	"Stop",
})

local DEFAULT_SIGNAL_CONSTRUCTOR: () -> SignalLike<...any> = function()
	if not signalWarned then
		warn(
			`[MiCleaner] not using a custom signal it's highly advised to use a custom signal using the "UseSignal" function`
		)
		signalWarned = true
	end

	local callbacks = {}

	return {
		Connect = function(self, callback)
			callbacks[callback] = true
			return {
				Connected = true,
				Disconnect = function(self)
					self.Connected = false
					callbacks[callback] = nil
				end,
			}
		end,
		Once = function(self, callback)
			local cn
			cn = self:Connect(function(...)
				if cn then
					cn:Disconnect()
				end
				callback(...)
			end)
			return cn
		end,
		Wait = function(self)
			local thread = coroutine.running()
			local cn
			cn = self:Connect(function(...)
				if cn then
					cn:Disconnect()
				end
				task.spawn(thread, ...)
			end)
			return coroutine.yield()
		end,
		Fire = function(self, ...)
			for callback in callbacks do
				go(callback, ...)
			end
		end,
		Destroy = function(self)
			table.clear(callbacks)
		end,
	}
end

----- functions -----
local table_pack = table.pack
local table_unpack = table.unpack
local table_clear = table.clear

local function GetCleanUpFunctionFromObject(
	Obj: Cleanable,
	CleanUpMethod: string?,
	level: number
): Typedef.CleanUpFunction
	if not Obj then
		error(`Invalid object got nil`, level)
	end

	if typeof(Obj) == "function" then
		return Obj
	end

	if typeof(Obj) == "thread" then
		return function()
			local ok, result = pcall(coroutine.close, Obj)
			if not ok then
				warn(`[MiCleaner] Failed to close thread: {result}`)
			end
		end
	end

	if typeof(Obj) == "table" then
		if CleanUpMethod then
			local method = Obj[CleanUpMethod]
			if method and typeof(method) == "function" then
				return method
			end
			error(`[MiCleaner] Invalid clean up method '{CleanUpMethod}' for object {Obj}`, level)
		end

		for _, name in DEFAULT_CLEAN_UP_METHODS do
			local method = Obj[name] or Obj[name:lower()]
			if method and typeof(method) == "function" then
				return method
			end
		end
		error(`[MiCleaner] no default clean up methods for object {Obj}`, level)
	end

	if typeof(Obj) == "Instance" then
		return Obj.Destroy
	end

	if typeof(Obj) == "RBXScriptConnection" then
		return Obj.Disconnect
	end

	error(`Unsupported object type: {typeof(Obj)}`, level)
end

local function AssertSignalLike(obj: any)
	if
		typeof(obj) ~= "RBXScriptSignal"
		and (typeof(obj) ~= "table" or typeof(obj.Connect) ~= "function" or typeof(obj.Once) ~= "function")
	then
		error(`[MiCleaner] Invalid argument #1 (RBXScriptSignal or SignalLike expected, got {typeof(obj)})`, 3)
	end
end

local function CheckIfCleaning(self: CleanerInternal, methodName: string)
	if self._isCleaning then
		error(`[MiCleaner] called MiCleaner:{methodName} while cleaning`, 3)
	end
end

----- Class -----
local MiCleaner: CleanerClass

local function Add<T>(self: CleanerInternal, cleanable: Cleanable & T, cleanUpMethod: keyof<T>?): T
	CheckIfCleaning(self, `Add`)
	self._CleanEntries[cleanable] = GetCleanUpFunctionFromObject(cleanable, cleanUpMethod, 3)
	return cleanable
end

local function Clone(self: CleanerInternal, instance: Instance)
	CheckIfCleaning(self, `Clone`)
	return Add(self, instance:Clone())
end

local function Construct<T, A...>(self: CleanerInternal, class: Constructable<T, A...>, cleanUpMethod: keyof<T>?, ...: A...)
	CheckIfCleaning(self, `Construct`)

	local object = if typeof(class) == "table"
		then class.new(...)
		elseif typeof(class) == "function" then class(...)
		else error(`Invalid argument #1 to 'Cleaner:Construct' (got "{typeof(class)}")`, 2)

	return Add(self, object, cleanUpMethod)
end

local function Extend(self: CleanerInternal)
	CheckIfCleaning(self, `Extend`)
	return Construct(self, MiCleaner.new, "Destroy")
end

local function Constructor<T, A...>(self: CleanerInternal, class: Constructable<T, A...>, cleanUpMethod: keyof<T>?)
	CheckIfCleaning(self, `Constructor`)
	return function(...: A...)
		return Construct(self, class, cleanUpMethod, ...)
	end
end

local function Remove(self: CleanerInternal, cleanable: Cleanable)
	CheckIfCleaning(self, `Remove`)

	local cleanupFunction = self._CleanEntries[cleanable]
	if cleanupFunction then
		go(cleanupFunction, cleanable)
		self._CleanEntries[cleanable] = nil
	end
end

local function Untrack(self: CleanerInternal, cleanable: Cleanable)
	CheckIfCleaning(self, `Untrack`)
	self._CleanEntries[cleanable] = nil
end

local function Connect<T...>(self: CleanerInternal, signal: SignalLike<T...> | RBXScriptSignal<T...>, callback: (T...) -> ())
	CheckIfCleaning(self, `Connect`)
	AssertSignalLike(signal)

	local cn = (signal :: SignalLike<T...>):Connect(callback)
	self._CleanEntries[cn] = cn.Disconnect

	return cn
end

local function Once<T...>(self: CleanerInternal, signal: SignalLike<T...> | RBXScriptSignal<T...>, callback: (T...) -> ())
	CheckIfCleaning(self, `Once`)
	AssertSignalLike(signal)

	local cn = (signal :: SignalLike<T...>):Once(callback)

	self._CleanEntries[cn] = cn.Disconnect

	return cn
end

local function ConnectWith<T...>(
	self: CleanerInternal,
	signal: SignalLike<...any> | RBXScriptSignal<...any>,
	callback: (T...) -> (),
	...: T...
)
	CheckIfCleaning(self, `ConnectWith`)
	AssertSignalLike(signal)

	local n = select("#", ...)
	local args = table_pack(... :: any)

	local cn = (signal :: SignalLike<>):Connect(function()
		callback(table_unpack(args, 1, n))
	end)

	self._CleanEntries[cn] = cn.Disconnect

	return cn
end

local function OnceWith<T...>(
	self: CleanerInternal,
	signal: SignalLike<...any> | RBXScriptSignal<...any>,
	callback: (T...) -> (),
	...: T...
)
	CheckIfCleaning(self, `Once`)
	AssertSignalLike(signal)

	local n = select("#", ...)
	local args = table_pack(... :: any)

	local cn = (signal :: SignalLike<>):Once(function()
		callback(table_unpack(args, 1, n))
	end)

	self._CleanEntries[cn] = cn.Disconnect

	return cn
end

local function Clean(self: CleanerInternal)
	if self._isDestroyed then
		return
	end

	CheckIfCleaning(self, `Clean`)
	self._isCleaning = true

	for obj, cleanupFunction in self._CleanEntries do
		go(cleanupFunction, obj)
	end

	table_clear(self._CleanEntries)

	self.OnClean:Fire()
	self._isCleaning = false
end

local function Attach(self: CleanerInternal, instance: Instance)
	CheckIfCleaning(self, `Attach`)
	if not instance:IsDescendantOf(game) then
		error(`Instance is not a descendant of game`, 2)
	end

	OnceWith(self, instance.Destroying, Clean, self)
end

local function Destroy(self: CleanerInternal)
	if self._isDestroyed then
		return
	end

	Clean(self)

	self._isDestroyed = true
	self.OnClean:Destroy()
end

MiCleaner = {
	new = function(): CleanerObject
		local self: CleanerInternal = {

			OnClean = DEFAULT_SIGNAL_CONSTRUCTOR(),
			_CleanEntries = {},
			_isCleaning = false,
			_isDestroyed = false,

			Add = Add,
			Clone = Clone,
			Construct = Construct,
			Constructor = Constructor,
			Extend = Extend,
			Remove = Remove,
			Untrack = Untrack,
			Connect = Connect,
			Once = Once,
			Attach = Attach,
			Clean = Clean,
			Destroy = Destroy,
			ConnectWith = ConnectWith,
			OnceWith = OnceWith,
		}

		return self
	end,

	UseSignal = function(SignalCn: () -> SignalLike<...any>)
		DEFAULT_SIGNAL_CONSTRUCTOR = SignalCn
	end,
}

return MiCleaner
