export type CleanUpFunction = (obj: any) -> ()
export type Constructable<T, A...> = { new: (A...) -> T } | (A...) -> T

type ConnectionLike = {
	Connected: boolean,
	Disconnect: (self: ConnectionLike) -> (),
}

export type SignalLike<T...> = {
	Fire: (self: SignalLike<T...>, T...) -> (),
	Connect: (self: SignalLike<T...>, Callback: (T...) -> ()) -> ConnectionLike,
	Wait: (self: SignalLike<T...>) -> T...,
	Once: (self: SignalLike<T...>, Callback: (T...) -> ()) -> ConnectionLike,
	Destroy: (self: SignalLike<T...>) -> (),
}

export type Cleanable =
	Instance
	| SignalLike<...any>
	| ConnectionLike
	| thread
	| { [string]: any }
	| RBXScriptConnection
	| (...any) -> ...any

type PrivateAttributes = {
	_isCleaning: boolean,
	_isDestroyed: boolean,
	_CleanEntries: { [Cleanable]: CleanUpFunction },
}

export type CleanerObject = {
	read OnClean: SignalLike<...any>,
	read Add: <T>(self: CleanerObject, cleanable: Cleanable & T, cleanUpMethod: keyof<T>?) -> T,
	read Clone: <T>(self: CleanerObject, instance: Instance & T) -> T,
	read Extend: (self: CleanerObject) -> CleanerObject,
	read Construct: <T, A...>(self: CleanerObject, Class: Constructable<T, A...>, cleanUpMethod: keyof<T>?, A...) -> T,
	read Constructor: <T, A...>(
		self: CleanerObject,
		Class: Constructable<T, A...>,
		cleanUpMethod: keyof<T>?
	) -> (A...) -> T,
	read Remove: (self: CleanerObject, cleanable: Cleanable) -> (),
	read Untrack: (self: CleanerObject, cleanable: Cleanable) -> (),
	read Connect: <T...>(
		self: CleanerObject,
		signal: SignalLike<T...> | RBXScriptSignal<T...>,
		callback: (T...) -> ()
	) -> ConnectionLike,

	read Once: <T...>(
		self: CleanerObject,
		signal: SignalLike<T...> | RBXScriptSignal<T...>,
		callback: (T...) -> ()
	) -> ConnectionLike,

	read ConnectWith: <T...>(
		self: CleanerObject,
		signal: SignalLike<...any> | RBXScriptSignal<...any>,
		callback: (T...) -> (),
		T...
	) -> ConnectionLike,

	read OnceWith: <T...>(
		self: CleanerObject,
		signal: SignalLike<...any> | RBXScriptSignal<...any>,
		callback: (T...) -> (),
		T...
	) -> ConnectionLike,

	read Attach: (self: CleanerObject, instance: Instance) -> (),
	read Clean: (self: CleanerObject) -> (),
	read Destroy: (self: CleanerObject) -> (),
}

export type CleanerInternal = CleanerObject & PrivateAttributes

export type CleanerClass = {
	read new: () -> CleanerObject,
	read UseSignal: (SignalCn: () -> SignalLike<...any>) -> (),
}

return {}
