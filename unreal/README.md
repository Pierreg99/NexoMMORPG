# NEXO · Unreal Engine 5

Native C++ migration targeting **Unreal Engine 5.6**. The browser client remains available in `client/` as the existing tested prototype.

This first migration checkpoint contains the project/module/target configuration and portable terrain, interaction and cooldown rules. The native worlds, UI and asset-import pipeline are being added in subsequent commits on the same branch.

The execution environment has **no Unreal Editor or Unreal SDK**. A successful Unreal compilation, editor run or packaged-device test is not claimed. Portable rules can be compiled without Unreal:

```bash
g++ -std=c++17 -Wall -Wextra -Werror -Iunreal/Source/NexoMMORPG/Public unreal/Tests/rules.cpp -o /tmp/nexo-native-rules
/tmp/nexo-native-rules
```
