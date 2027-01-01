# Paradox 1.1 Beta 1

**What if ASM had never been removed?**

兩版共用 ASM 核心，在計算機的 APPS 選單裡都叫 **Paradox**，安裝程式也都叫 `PARADOX.8xp`。請只選一版，並先備份計算機資料。安裝程式需要已有可執行 ASM 的環境。

- **Paradox** 的安裝檔為 5,451 bytes。開啟一次啟用，再開一次停用。狀態提示會自動消失。沒有設定面板、動畫、教學或儲存紀錄。
- **Paradox-UI** 的安裝檔為 60,398 bytes。保留教學、動畫、設定與 About。啟用後再開啟會進入設定，只記錄教學完成狀態。

兩版的 ASM、TI-BASIC 呼叫、AsmComp、直接執行、CATALOG、HELP 和錯誤處理功能相同。標準版的安裝檔小 54,947 bytes。安裝檔大小無法直接換算成可用的 Archive 空間。

## 如何安裝或更新

1. 從舊版更新或切換版本時，先停用舊版。有設定頁的版本請選 **Disable Paradox** 並確認。標準版先在 CATALOG 確認已啟用才開啟 App 停用，看到 **ASM Disabled** 就不要再開。
2. 在 **2nd → + → Mem Management/Delete → Apps** 移除舊 Paradox，並在 **Prgm** 移除舊安裝程式 PARADOX。保留 YUZUCFGA 和 YUZUCFGB。初次安裝可略過前兩步。
3. 解壓所選版本，只傳送該版的 `PARADOX.8xp`。透過現有的 ASM 環境執行 PARADOX。安裝成功後按 ENTER，再按 CLEAR 保留安裝程式。
4. 開啟 **APPS → Paradox**。UI 版首次使用時請完成教學。按 **2nd → 0** 確認 CATALOG 裡出現 `Asm(`、`AsmComp(` 和 `Asm84CEPrgm`。
5. `examples/` 的四個範例皆非必要。傳送前請確認沒有同名檔案，編譯範例另會建立 PXSHOW。

若發生 Flash 寫入或驗證錯誤，請先停止操作，避免執行或刪除不完整的 App。詳見[疑難排解](../README.md#troubleshooting)。

## 測試範圍

Beta 1 使用 Alpha 12 的核心，版本及圖形資源已重新編譯。作者曾在 Rev AC 實機試用 Alpha 12。Beta 1 本次 54 組測試都通過，驗證環境為 CEmu Rev M、TI-84 Plus CE Python、英文 TI-OS 5.8.1.0012。其他系統、語言、TI-83 Premium CE、第三方 Hook 共存及實機斷電仍待驗證。

[英文說明](../README.md) · [版本紀錄](../CHANGELOG.md) · [完整測試](../tests/results/beta1/README.md) · [作者與授權](../THIRD_PARTY.md)
