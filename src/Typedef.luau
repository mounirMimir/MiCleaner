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

type PublicAttributes = {
	read OnClean: SignalLike<...any>,
}

type PrivateAttributes = {
	_isCleaning: boolean,
	_isDestroyed: boolean,
	_CleanEntries: { [Cleanable]: CleanUpFunction },
}

type PublicMethods<S, E> = {
	read Add: <T>(self: S, cleanable: Cleanable & T, cleanUpMethod: keyof<T>?) -> T,
	read Clone: <T>(self: S, instance: Instance & T) -> T,
	read Extend: (self: S) -> E,
	read Construct: <T, A...>(self: S, Class: Constructable<T, A...>, cleanUpMethod: keyof<T>?, A...) -> T,
	read Constructor: <T, A...>(self: S, Class: Constructable<T, A...>, cleanUpMethod: keyof<T>?) -> (A...) -> T,
	read Remove: (self: S, cleanable: Cleanable) -> (),
	read Untrack: (self: S, cleanable: Cleanable) -> (),
	read Connect: <T...>(
		self: S,
		signal: SignalLike<T...> | RBXScriptSignal<T...>,
		callback: (T...) -> ()
	) -> ConnectionLike,

	read Once: <T...>(
		self: S,
		signal: SignalLike<T...> | RBXScriptSignal<T...>,
		callback: (T...) -> ()
	) -> ConnectionLike,

	read ConnectWith: <T...>(
		self: S,
		signal: SignalLike<...any> | RBXScriptSignal<...any>,
		callback: (T...) -> (),
		T...
	) -> ConnectionLike,

	read OnceWith: <T...>(
		self: S,
		signal: SignalLike<...any> | RBXScriptSignal<...any>,
		callback: (T...) -> (),
		T...
	) -> ConnectionLike,

	read Attach: (self: S, instance: Instance) -> (),
	read Clean: (self: S) -> (),
	read Destroy: (self: S) -> (),
}

export type CleanerObject = PublicAttributes & PublicMethods<any, CleanerObject>
export type CleanerInternal = CleanerObject & PrivateAttributes

export type CleanerClass = {
	read new: () -> CleanerObject,
	read UseSignal: (SignalCn: () -> SignalLike<...any>) -> (),
}

return {}
