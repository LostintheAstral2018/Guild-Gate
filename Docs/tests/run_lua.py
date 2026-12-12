"""Run focused Lua assertions with the system Lua 5.4 shared library (no downloads)."""
import ctypes, pathlib, sys
lib=ctypes.CDLL('liblua5.4.so.0')
lib.luaL_newstate.restype=ctypes.c_void_p
lib.luaL_openlibs.argtypes=[ctypes.c_void_p]
lib.luaL_loadstring.argtypes=[ctypes.c_void_p,ctypes.c_char_p]
lib.lua_pcallk.argtypes=[ctypes.c_void_p,ctypes.c_int,ctypes.c_int,ctypes.c_int,ctypes.c_longlong,ctypes.c_void_p]
lib.lua_tolstring.argtypes=[ctypes.c_void_p,ctypes.c_int,ctypes.POINTER(ctypes.c_size_t)]
lib.lua_tolstring.restype=ctypes.c_char_p
lib.lua_close.argtypes=[ctypes.c_void_p]
root=pathlib.Path(__file__).resolve().parents[2]
code="assert(loadfile(%r))(%r)" % (str(root/'Docs/tests'/(sys.argv[1] if len(sys.argv)>1 else 'hotfix_42_2.lua')),str(root))
L=lib.luaL_newstate();lib.luaL_openlibs(L)
status=lib.luaL_loadstring(L,code.encode())
if not status: status=lib.lua_pcallk(L,0,-1,0,0,None)
if status: print(lib.lua_tolstring(L,-1,None).decode(),file=sys.stderr)
lib.lua_close(L)
sys.exit(bool(status))
