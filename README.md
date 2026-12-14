# Single-Phase-Transformer-Analyzer
Interactive MATLAB GUI for single-phase transformer analysis using Open-Circuit (OC) and Short-Circuit (SC) test data. Computes and visualizes primary/secondary equivalent circuits, phasor diagrams, efficiency, and voltage regulation curves.
# Single-Phase Transformer Design & Performance Analyzer

---

## Team Members
| Name & Surname | Student ID |
| :--- | :--- |
| Yildiz Aygunes | 230702069 |
| Arda Can Ozturk | 230702060 |

---

## Key Features
* **Flexible Test Data Input:** Accepts nameplate ratings ($S, V_1, V_2$), OC test data ($V_{oc}, I_{oc}, P_{oc}$), SC test data ($V_{sc}, I_{sc}, P_{sc}$), load power factor, and load type (`Lagging`, `Unity`, `Leading`). Supports measurements taken from either the **Primary (HV)** or **Secondary (LV)** side.
* **Dual Equivalent Circuit Schematics:** Automatically calculates and draws both **Primary-referred** and **Secondary-referred** equivalent circuits ($R_c, jX_m, R_{eq}, jX_{eq}$) side by side.
* **Interactive Phasor Diagram:** Plots reference voltage, load current, resistive drop ($I R_{eq}$), reactive drop ($j I X_{eq}$), and source voltage vectors with selectable reference side and **6x visual zoom** on impedance drops.
* **Performance Curves:**
  * **Efficiency vs. Load (%):** Multi-power-factor curves with automatic maximum-efficiency load point marker.
  * **Voltage Regulation vs. Power Factor:** Full curve from lagging to leading power factors highlighting `0.8 Lag`, `1.0 Unity`, and `0.8 Lead`.
* **KPI Dashboard & Results Table:** Displays real-time linear gauges for efficiency and voltage regulation, core/copper loss cards, a full summary table, and key LaTeX equations.

---

## Requirements
* **MATLAB** (R2020b or newer recommended for `uifigure`, `uigridlayout`, and `uigauge` components)
* No additional toolboxes required.

---

## How to Run
1. Download `EEC_Project_TransformerAnalyzer.m` (or click **Code → Download ZIP** and extract).
2. Open the file in MATLAB.
3. Click **Run** or type the following command in the MATLAB Command Window:
   ```matlab
   EEC_Project_TransformerAnalyzer
