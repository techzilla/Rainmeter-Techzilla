# Validation

Run these commands from the repository root:

```sh
python tools/generate_adapter_slots.py --check
python tools/generate_storage_slots.py --check
python tests/check_configuration.py
lua tests/network_layout_mock.lua
lua tests/storage_layout_mock.lua
```

Both mocks can also run with `luatex --luaonly`. They use placeholder data and validate controller state changes, not real rendering, Windows APIs or plugin behavior. Static checks cover all six loadable INIs, referenced includes/styles/measures, and both dynamic slot contracts. The Windows/Rainmeter smoke test described in the implementation guide remains required.
