//=============================================================================
// NabNatives: anchor for the native module NabCompat.so / NabCompat.dll, which
// implements the natives Nerf Arena Blast's own Core.dll added (Core.Object
// SetTrace/GetTrace/SetConfigString/GetConfigString, indices 737..740).
// The engine only binds a native module if its package has a native class.
//=============================================================================
class NabNatives extends Object
	native;
