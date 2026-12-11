# GLSL Compiler driver for Niobium

This driver provides GLSL compilation facilities for Niobium (currently in the `refactor` branch!)

To use the driver, make sure the niocfg.ini file specifies `(lib)niobium_glsl.dll/so/dylib` as the driver for
your given platform and architecture.


## Example `niocfg.ini`
```ini
[glsl]
linux-x86_64=libniobium_glsl.so
windows-x86_64=niobium_glsl.dll
osx-x86_64=libniobium_glsl.dylib
```