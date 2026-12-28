# Validation

Run these commands from the repository root:

```sh
python tools/generate_adapter_slots.py --check
python tests/check_configuration.py
lua tests/network_layout_mock.lua
```

The mock can also run with `luatex --luaonly tests/network_layout_mock.lua`. It uses placeholder data and validates controller state changes, not real rendering, Windows network APIs or plugin behavior. Static checks cover all eight loadable INIs, referenced includes/styles/measures, and adapter capacity. The Windows/Rainmeter smoke test described in the implementation guide remains required.
