function EEC_Project_TransformerAnalyzer
    % Tek Fazli Transformator Analiz Programi
    % Bosta (OC) ve Kisa Devre (SC) deney verileriyle esdeger devre,
    % fazor diyagrami, verim ve gerilim regulasyonu hesaplar.

    %% 0. DURUM DEGISKENLERI
    hasAnalyzed = false;     % Henuz analiz yapilip yapilmadigini tutar
    activeViewIdx = 1;       % Ekranda hangi gorunumun acik oldugunu tutar
    viewPanels = gobjects(0);% 4 gorunum panelini tutan dizi

    %% 1. RENK TEMASI (Acik Renkli Modern Arayuz)
    colors.bg      = [0.94 0.96 0.98];   % Arka plan rengi
    colors.header  = [0.09 0.16 0.26];   % Ust baslik seridi (lacivert)
    colors.panel   = [1.00 1.00 1.00];   % Kartlarin arka plani (beyaz)
    colors.plotBg  = [0.98 0.99 1.00];   % Grafik arka plani
    colors.input   = [0.95 0.97 0.99];   % Veri giris kutulari
    colors.text    = [0.12 0.16 0.22];   % Ana yazi rengi
    colors.muted   = [0.43 0.48 0.55];   % Soluk yazi rengi
    colors.border  = [0.82 0.86 0.90];   % Izgara ve cerceve rengi
    colors.accent  = [0.05 0.52 0.56];   % Vurgu rengi (petrol yesili)
    colors.navy    = [0.12 0.24 0.40];   % Koyu mavi
    colors.success = [0.08 0.56 0.36];   % Yesil (verim)
    colors.warning = [0.84 0.45 0.04];   % Turuncu (uyari/direnc)
    colors.danger  = [0.78 0.16 0.22];   % Kirmizi (hata/giris gerilimi)
    colors.voltage = [0.06 0.42 0.72];   % Mavi (gerilim/bobin)
    colors.current = [0.85 0.35 0.08];   % Koyu turuncu (akim)
    colors.purple  = [0.48 0.22 0.72];   % Mor (reaktans dusumu)

    % Ana pencereyi olustur
    fig = uifigure('Name', 'Single-Phase Transformer Design & Performance Suite', ...
        'Position', [40 30 1240 740], ...
        'Color', colors.bg);

    % Ekrani yukaridan asagiya 5 bolume ayir
    mainGrid = uigridlayout(fig, [5, 1]);
    mainGrid.RowHeight = {54, 134, 92, 38, '1x'};
    mainGrid.Padding = [10 10 10 10];
    mainGrid.RowSpacing = 8;
    mainGrid.BackgroundColor = colors.bg;

    %% 2. UST BASLIK CUBUGU (Baslik, Durum Lambasi ve Butonlar)
    headerPanel = uipanel(mainGrid, 'BackgroundColor', colors.header, 'BorderType', 'none');
    hdrGrid = uigridlayout(headerPanel, [1, 5]);
    hdrGrid.ColumnWidth = {'1x', 22, 115, 145, 90};
    hdrGrid.Padding = [14 8 14 8];
    hdrGrid.ColumnSpacing = 10;
    hdrGrid.BackgroundColor = colors.header;

    lblTitle = uilabel(hdrGrid, ...
        'Text', 'SINGLE-PHASE TRANSFORMER ANALYZER   |   OC & SC Test Suite', ...
        'FontSize', 16, 'FontWeight', 'bold', 'FontColor', [1 1 1]);
    lblTitle.Layout.Column = 1;

    % Analiz durumunu gosteren kucuk isik (gri: bekliyor, yesil: hazir, kirmizi: hata)
    statusLamp = uilamp(hdrGrid, 'Color', [0.65 0.70 0.76]);
    statusLamp.Layout.Column = 2;

    lblStatus = uilabel(hdrGrid, 'Text', 'Waiting Input', ...
        'FontSize', 11.5, 'FontWeight', 'bold', ...
        'FontColor', [0.82 0.87 0.92], 'HorizontalAlignment', 'left');
    lblStatus.Layout.Column = 3;

    % Hesaplamayi baslatan buton
    btnCalc = uibutton(hdrGrid, ...
        'Text', 'ANALYZE', ...
        'FontSize', 13, 'FontWeight', 'bold', ...
        'BackgroundColor', colors.accent, 'FontColor', 'white', ...
        'ButtonPushedFcn', @(~,~) runAnalysis());
    btnCalc.Layout.Column = 4;

    % Tum kutulari ve grafikleri temizleyen buton
    btnClear = uibutton(hdrGrid, ...
        'Text', 'RESET', ...
        'FontSize', 12, 'FontWeight', 'bold', ...
        'BackgroundColor', [0.24 0.32 0.42], 'FontColor', [0.95 0.97 1], ...
        'ButtonPushedFcn', @(~,~) clearAll());
    btnClear.Layout.Column = 5;

    %% 3. VERI GIRIS KARTLARI (Yan Yana 3 Kart)
    inputStrip = uigridlayout(mainGrid, [1, 3]);
    inputStrip.ColumnWidth = {'1.55x', '1x', '1x'};
    inputStrip.Padding = [0 0 0 0];
    inputStrip.ColumnSpacing = 10;
    inputStrip.BackgroundColor = colors.bg;

    % --- Kart 1: Etiket Bilgileri ve Yuk Ayarlari ---
    cardName = uipanel(inputStrip, 'Title', 'NAMEPLATE & LOAD SETTINGS', ...
        'FontSize', 11, 'FontWeight', 'bold', ...
        'ForegroundColor', colors.navy, 'BackgroundColor', colors.panel);
    gName = uigridlayout(cardName, [3, 4]);
    gName.Padding = [8 6 10 6];
    gName.RowSpacing = 5;
    gName.ColumnSpacing = 8;
    gName.ColumnWidth = {'1.05x', '0.95x', '1.05x', '1.1x'};
    gName.BackgroundColor = colors.panel;

    createLabel(gName, 'Rated S (VA):', 1, 1);
    edt_S = createEmptyField(gName, 1, 2);

    createLabel(gName, 'Test Side:', 1, 3);
    dd_TestSide = uidropdown(gName, ...
        'Items', {'Primary (HV)', 'Secondary (LV)'}, ...
        'Value', 'Primary (HV)', ...
        'BackgroundColor', colors.input, ...
        'FontColor', colors.text, 'FontSize', 11);
    dd_TestSide.Layout.Row = 1; dd_TestSide.Layout.Column = 4;

    createLabel(gName, 'V1 Primary (V):', 2, 1);
    edt_V1 = createEmptyField(gName, 2, 2);

    createLabel(gName, 'V2 Second. (V):', 2, 3);
    edt_V2 = createEmptyField(gName, 2, 4);

    createLabel(gName, 'Load PF:', 3, 1);
    edt_PF = createEmptyField(gName, 3, 2);

    createLabel(gName, 'Load Type:', 3, 3);
    dd_LoadType = uidropdown(gName, ...
        'Items', {'Lagging', 'Unity', 'Leading'}, ...
        'Value', 'Lagging', ...
        'BackgroundColor', colors.input, ...
        'FontColor', colors.text, 'FontSize', 11, ...
        'ValueChangedFcn', @(~,~) onLoadTypeChanged());
    dd_LoadType.Layout.Row = 3; dd_LoadType.Layout.Column = 4;

    % --- Kart 2: Bosta (Acik Devre) Deneyi Verileri ---
    cardOC = uipanel(inputStrip, 'Title', 'OPEN-CIRCUIT TEST (OC)', ...
        'FontSize', 11, 'FontWeight', 'bold', ...
        'ForegroundColor', colors.voltage, 'BackgroundColor', colors.panel);
    gOC = uigridlayout(cardOC, [3, 2]);
    gOC.Padding = [10 6 12 6];
    gOC.RowSpacing = 5;
    gOC.ColumnWidth = {'1x', '1.15x'};
    gOC.BackgroundColor = colors.panel;

    createLabel(gOC, 'Voc (V):', 1, 1); edt_Voc = createEmptyField(gOC, 1, 2);
    createLabel(gOC, 'Ioc (A):', 2, 1); edt_Ioc = createEmptyField(gOC, 2, 2);
    createLabel(gOC, 'Poc (W):', 3, 1); edt_Poc = createEmptyField(gOC, 3, 2);

    % --- Kart 3: Kisa Devre Deneyi Verileri ---
    cardSC = uipanel(inputStrip, 'Title', 'SHORT-CIRCUIT TEST (SC)', ...
        'FontSize', 11, 'FontWeight', 'bold', ...
        'ForegroundColor', colors.warning, 'BackgroundColor', colors.panel);
    gSC = uigridlayout(cardSC, [3, 2]);
    gSC.Padding = [10 6 12 6];
    gSC.RowSpacing = 5;
    gSC.ColumnWidth = {'1x', '1.15x'};
    gSC.BackgroundColor = colors.panel;

    createLabel(gSC, 'Vsc (V):', 1, 1); edt_Vsc = createEmptyField(gSC, 1, 2);
    createLabel(gSC, 'Isc (A):', 2, 1); edt_Isc = createEmptyField(gSC, 2, 2);
    createLabel(gSC, 'Psc (W):', 3, 1); edt_Psc = createEmptyField(gSC, 3, 2);

    %% 4. OZET GOSTERGE SERIDI (Verim, Regulasyon ve Kayiplar)
    kpiStrip = uigridlayout(mainGrid, [1, 6]);
    kpiStrip.ColumnWidth = {'1.55x', '1.55x', '0.85x', '0.85x', '0.85x', '0.95x'};
    kpiStrip.Padding = [0 0 0 0];
    kpiStrip.ColumnSpacing = 8;
    kpiStrip.BackgroundColor = colors.bg;

    % Verim gostergesi (yatay cubuk)
    cardEff = uipanel(kpiStrip, 'BackgroundColor', colors.panel);
    gEff = uigridlayout(cardEff, [2, 1]);
    gEff.RowHeight = {22, '1x'};
    gEff.Padding = [10 5 10 4];
    gEff.RowSpacing = 2;
    gEff.BackgroundColor = colors.panel;

    lblEffVal = uilabel(gEff, 'Text', 'Efficiency (η): -', ...
        'FontSize', 11.5, 'FontWeight', 'bold', 'FontColor', colors.success);

    gaugeEff = uigauge(gEff, 'linear');
    gaugeEff.Limits = [0 100];
    gaugeEff.MajorTicks = [0 25 50 75 100];
    gaugeEff.ScaleColors = [colors.danger; colors.warning; colors.success];
    gaugeEff.ScaleColorLimits = [0 75; 75 90; 90 100];
    gaugeEff.FontColor = colors.muted;
    gaugeEff.BackgroundColor = colors.panel;
    gaugeEff.Value = 0;

    % Gerilim regulasyonu gostergesi (yatay cubuk)
    cardVR = uipanel(kpiStrip, 'BackgroundColor', colors.panel);
    gVR = uigridlayout(cardVR, [2, 1]);
    gVR.RowHeight = {22, '1x'};
    gVR.Padding = [10 5 10 4];
    gVR.RowSpacing = 2;
    gVR.BackgroundColor = colors.panel;

    lblVRVal = uilabel(gVR, 'Text', 'Voltage Reg. (VR): -', ...
        'FontSize', 11.5, 'FontWeight', 'bold', 'FontColor', colors.warning);

    gaugeVR = uigauge(gVR, 'linear');
    gaugeVR.Limits = [-10 10];
    gaugeVR.MajorTicks = [-10 -5 0 5 10];
    gaugeVR.ScaleColors = [colors.voltage; colors.success; colors.warning; colors.danger];
    gaugeVR.ScaleColorLimits = [-10 -2; -2 3; 3 6; 6 10];
    gaugeVR.FontColor = colors.muted;
    gaugeVR.BackgroundColor = colors.panel;
    gaugeVR.Value = 0;

    % 4 adet kucuk ozet sayi karti
    txt_Ratio  = createKPICard(kpiStrip, 'TURNS RATIO (a)', '-', colors.voltage);
    txt_Pcore  = createKPICard(kpiStrip, 'CORE LOSS (Pc)', '-', colors.warning);
    txt_Pcu    = createKPICard(kpiStrip, 'COPPER LOSS (Pcu)', '-', colors.current);
    txt_MaxEff = createKPICard(kpiStrip, 'MAX EFF. LOAD', '-', colors.success);

    %% 5. EKRAN GECIS BUTONLARI (4 Gorunum Arasinda Gecis)
    navPanel = uipanel(mainGrid, 'BackgroundColor', colors.panel);
    navGrid = uigridlayout(navPanel, [1, 4]);
    navGrid.Padding = [5 4 5 4];
    navGrid.ColumnSpacing = 6;
    navGrid.BackgroundColor = colors.panel;

    navNames = {
        '1. Equivalent Circuits (Pri & Sec)', ...
        '2. Phasor Vector Diagram', ...
        '3. Performance Curves (VR & η)', ...
        '4. Results Table & Formulas'
    };
    navButtons = gobjects(1, 4);
    for bIdx = 1:4
        navButtons(bIdx) = uibutton(navGrid, ...
            'Text', navNames{bIdx}, ...
            'FontSize', 12, 'FontWeight', 'bold', ...
            'UserData', bIdx, ...
            'ButtonPushedFcn', @(src,~) switchView(src.UserData));
        navButtons(bIdx).Layout.Row = 1;
        navButtons(bIdx).Layout.Column = bIdx;
    end

    %% 6. ALT CALISMA ALANI (4 Gorunumun Yerlestigi Tasiyici Panel)
    workspaceHost = uipanel(mainGrid, ...
        'BorderType', 'none', ...
        'BackgroundColor', colors.bg, ...
        'AutoResizeChildren', 'off', ...
        'SizeChangedFcn', @(~,~) resizeViews());

    % --- GORUNUM 1: Primer ve Sekonder Esdeger Devreler (Yan Yana) ---
    pnlView1 = uipanel(workspaceHost, 'BackgroundColor', colors.panel, 'Position', [1 1 1200 380]);

    circGrid = uigridlayout(pnlView1, [1, 2]);
    circGrid.BackgroundColor = colors.panel;
    circGrid.Padding = [10 10 10 10];
    circGrid.ColumnSpacing = 12;

    axPriCirc = uiaxes(circGrid);
    styleSchematicAxes(axPriCirc, colors);

    axSecCirc = uiaxes(circGrid);
    styleSchematicAxes(axSecCirc, colors);

    % --- GORUNUM 2: Fazor Diyagrami ---
    pnlView2 = uipanel(workspaceHost, 'BackgroundColor', colors.panel, 'Position', [1 1 1200 380], 'Visible', 'off');

    phGrid = uigridlayout(pnlView2, [1, 2]);
    phGrid.ColumnWidth = {235, '1x'};
    phGrid.BackgroundColor = colors.panel;
    phGrid.Padding = [10 10 10 10];
    phGrid.ColumnSpacing = 12;

    % Fazor ayarlari kutusu (sol taraf)
    phCtrlPanel = uipanel(phGrid, 'Title', 'PHASOR VIEW CONTROLS', ...
        'FontWeight', 'bold', 'FontSize', 11, ...
        'ForegroundColor', colors.navy, 'BackgroundColor', colors.bg);
    phCtrlGrid = uigridlayout(phCtrlPanel, [6, 1]);
    phCtrlGrid.RowHeight = {22, 28, 12, 28, '1x', 65};
    phCtrlGrid.Padding = [12 12 12 12];
    phCtrlGrid.BackgroundColor = colors.bg;

    uilabel(phCtrlGrid, 'Text', 'Reference Side:', ...
        'FontColor', colors.text, 'FontWeight', 'bold', 'FontSize', 11);

    dd_PhasorSide = uidropdown(phCtrlGrid, ...
        'Items', {'Secondary (LV)', 'Primary (HV)'}, ...
        'Value', 'Secondary (LV)', ...
        'BackgroundColor', colors.panel, 'FontColor', colors.text, ...
        'ValueChangedFcn', @(~,~) refreshIfAnalyzed());

    uilabel(phCtrlGrid, 'Text', ''); % Bosluk

    chk_ZoomDrops = uicheckbox(phCtrlGrid, ...
        'Text', 'Visual Zoom on Drops (x6)', ...
        'Value', true, 'FontColor', colors.text, 'FontWeight', 'bold', ...
        'ValueChangedFcn', @(~,~) refreshIfAnalyzed());

    uilabel(phCtrlGrid, 'Text', ''); % Esnek bosluk

    uilabel(phCtrlGrid, ...
        'Text', sprintf('Tip: Toggle zoom to compare\nreal-scale vs. magnified\nimpedance drops.'), ...
        'FontColor', colors.muted, 'FontSize', 10.5);

    % Fazor cizim ekseni (sag taraf)
    axPhasor = uiaxes(phGrid);
    stylePlotAxes(axPhasor, colors);
    axPhasor.XAxisLocation = 'origin';
    axPhasor.YAxisLocation = 'origin';

    % --- GORUNUM 3: Verim ve Gerilim Regulasyonu Grafikleri ---
    pnlView3 = uipanel(workspaceHost, 'BackgroundColor', colors.panel, 'Position', [1 1 1200 380], 'Visible', 'off');

    perfGrid = uigridlayout(pnlView3, [1, 2]);
    perfGrid.BackgroundColor = colors.panel;
    perfGrid.Padding = [12 10 12 10];
    perfGrid.ColumnSpacing = 14;

    axEff = uiaxes(perfGrid);
    stylePlotAxes(axEff, colors);

    axVR = uiaxes(perfGrid);
    stylePlotAxes(axVR, colors);

    % --- GORUNUM 4: Sonuc Tablosu ve Formuller ---
    pnlView4 = uipanel(workspaceHost, 'BackgroundColor', colors.panel, 'Position', [1 1 1200 380], 'Visible', 'off');

    thGrid = uigridlayout(pnlView4, [1, 2]);
    thGrid.ColumnWidth = {'1.45x', '1x'};
    thGrid.BackgroundColor = colors.panel;
    thGrid.Padding = [12 10 12 10];
    thGrid.ColumnSpacing = 14;

    % Tum sonuclarin listelendigi tablo
    tblResults = uitable(thGrid);
    tblResults.ColumnName = {'Parameter / Output', 'Primary Side (HV)', 'Secondary Side (LV)', 'Notes'};
    tblResults.ColumnWidth = {195, 115, 115, 'auto'};
    tblResults.RowName = {};
    tblResults.BackgroundColor = [1.00 1.00 1.00; 0.95 0.97 0.99];
    tblResults.ForegroundColor = colors.text;
    tblResults.FontSize = 11.5;

    % Kullanilan formullerin gosterildigi panel
    pnlMath = uipanel(thGrid, 'Title', 'KEY MATHEMATICAL FORMULAS', ...
        'TitlePosition', 'centertop', 'FontWeight', 'bold', 'FontSize', 11.5, ...
        'ForegroundColor', colors.navy, 'BackgroundColor', colors.bg);

    mathGrid = uigridlayout(pnlMath, [4, 1]);
    mathGrid.BackgroundColor = colors.bg;
    mathGrid.Padding = [8 8 8 8];

    uilabel(mathGrid, 'Text', '$$ R_c = \frac{V_{oc}^2}{P_{oc}}, \quad X_m = \frac{1}{\sqrt{(I_{oc}/V_{oc})^2 - (1/R_c)^2}} $$', ...
        'Interpreter', 'latex', 'FontSize', 13.5, 'FontColor', colors.text, 'HorizontalAlignment', 'center');

    uilabel(mathGrid, 'Text', '$$ R_{eq} = \frac{P_{sc}}{I_{sc}^2}, \quad X_{eq} = \sqrt{\left(\frac{V_{sc}}{I_{sc}}\right)^2 - R_{eq}^2} $$', ...
        'Interpreter', 'latex', 'FontSize', 13.5, 'FontColor', colors.text, 'HorizontalAlignment', 'center');

    uilabel(mathGrid, 'Text', '$$ VR(\%) = \frac{|V_1/a| - V_2}{V_2} \times 100, \quad Z_S = \frac{Z_P}{a^2} $$', ...
        'Interpreter', 'latex', 'FontSize', 13.5, 'FontColor', colors.text, 'HorizontalAlignment', 'center');

    uilabel(mathGrid, 'Text', '$$ \eta(\%) = \frac{S \cdot \mathrm{PF}}{S \cdot \mathrm{PF} + P_{cu} + P_{core}} \times 100 $$', ...
        'Interpreter', 'latex', 'FontSize', 13.5, 'FontColor', colors.text, 'HorizontalAlignment', 'center');

    % Program acildiginda panelleri boyutlandir, 1. gorunumu ac ve bos bekle
    viewPanels = [pnlView1, pnlView2, pnlView3, pnlView4];
    drawnow;
    resizeViews();
    switchView(1);
    resetVisuals();

    %% 7. ANA HESAPLAMA FONKSIYONU
    function runAnalysis()
        try
            % Kutulardaki sayilari oku ve pozitif olup olmadigini kontrol et
            S   = parsePositiveInput(edt_S,   'Rated S (VA)');
            V1  = parsePositiveInput(edt_V1,  'V1 Primary (V)');
            V2  = parsePositiveInput(edt_V2,  'V2 Secondary (V)');
            Voc = parsePositiveInput(edt_Voc, 'Voc (V)');
            Ioc = parsePositiveInput(edt_Ioc, 'Ioc (A)');
            Poc = parsePositiveInput(edt_Poc, 'Poc (W)');
            Vsc = parsePositiveInput(edt_Vsc, 'Vsc (V)');
            Isc = parsePositiveInput(edt_Isc, 'Isc (A)');
            Psc = parsePositiveInput(edt_Psc, 'Psc (W)');

            loadType = dd_LoadType.Value;
            testSide = dd_TestSide.Value;

            % Yuk tipi Unity ise guc faktorunu dogrudan 1 al
            if strcmp(loadType, 'Unity')
                pf_eff = 1.0;
            else
                pf_eff = parsePositiveInput(edt_PF, 'Load PF');
                if pf_eff > 1
                    error('Load PF must be between 0 and 1.');
                end
            end

            % Fiziksel tutarlilik kontrolu (aktif guc gorunur gucten buyuk olamaz)
            if Poc >= Voc * Ioc
                error('Invalid OC test data: Poc must be less than Voc * Ioc.');
            end
            if Psc >= Vsc * Isc
                error('Invalid SC test data: Psc must be less than Vsc * Isc.');
            end

            % Donusturme orani (a) ve nominal akimlar
            a = V1 / V2;
            I1_rated = S / V1;
            I2_rated = S / V2;

            % --- (a) Deney Verilerinden Esdeger Devre Elemanlarini Bul ---
            % Bosta deneyden paralel kol (Rc ve Xm)
            Y_oc = Ioc / Voc;
            Gc   = Poc / (Voc^2);
            Bm   = sqrt(max(0, Y_oc^2 - Gc^2));
            Rc_meas = 1 / Gc;
            Xm_meas = 1 / Bm;

            % Kisa devre deneyinden seri kol (Req ve Xeq)
            Z_sc = Vsc / Isc;
            Req_meas = Psc / (Isc^2);
            Xeq_meas = sqrt(max(0, Z_sc^2 - Req_meas^2));

            % Olculen tarafa gore hem primere hem sekondere indirge
            if strcmp(testSide, 'Primary (HV)')
                Rc_P  = Rc_meas;        Xm_P  = Xm_meas;
                Req_P = Req_meas;       Xeq_P = Xeq_meas;

                Rc_S  = Rc_P / (a^2);   Xm_S  = Xm_P / (a^2);
                Req_S = Req_P / (a^2);  Xeq_S = Xeq_P / (a^2);
            else
                Rc_S  = Rc_meas;        Xm_S  = Xm_meas;
                Req_S = Req_meas;       Xeq_S = Xeq_meas;

                Rc_P  = Rc_S * (a^2);   Xm_P  = Xm_S * (a^2);
                Req_P = Req_S * (a^2);  Xeq_P = Xeq_S * (a^2);
            end

            % --- (b) Gerilim Regulasyonu Hesaplari ---
            [VR_sel, V1p_sel, I2_vec_sel] = calcOperatingPoint(V2, I2_rated, Req_S, Xeq_S, pf_eff, loadType);
            [VR_08lag, ~, ~]  = calcOperatingPoint(V2, I2_rated, Req_S, Xeq_S, 0.8, 'Lagging');
            [VR_unity, ~, ~]  = calcOperatingPoint(V2, I2_rated, Req_S, Xeq_S, 1.0, 'Unity');
            [VR_08lead, ~, ~] = calcOperatingPoint(V2, I2_rated, Req_S, Xeq_S, 0.8, 'Leading');

            % --- (c) Kayiplar ve Verim Hesabi ---
            Pout_sel  = S * pf_eff;                 % Cikis gucu
            Pcu_fl    = (I2_rated^2) * Req_S;       % Tam yuk bakir kaybi
            Pcore_sel = (abs(V1p_sel)^2) / Rc_S;    % Yuk altindaki demir kaybi
            Pcore_nom = (V2^2) / Rc_S;              % Nominal demir kaybi
            Eff_sel   = (Pout_sel / (Pout_sel + Pcu_fl + Pcore_sel)) * 100;

            % Maksimum verimin gerceklestigi yuk orani
            x_maxEff = sqrt(Pcore_nom / Pcu_fl);

            % Ozet kartlari ve gostergeleri guncelle
            txt_Ratio.Text  = sprintf('%.2f : 1', a);
            txt_MaxEff.Text = sprintf('%.1f%%', x_maxEff * 100);
            txt_Pcore.Text  = sprintf('%.2f W', Pcore_sel);
            txt_Pcu.Text    = sprintf('%.2f W', Pcu_fl);

            gaugeEff.Value = max(0, min(100, Eff_sel));
            lblEffVal.Text = sprintf('Efficiency (PF=%.2f %s): %.2f%%', pf_eff, loadType, Eff_sel);

            % Regulasyon gostergesinin sinirlarini sonuca gore ayarla
            limVR = max(10, ceil(abs(VR_sel) * 1.35 / 5) * 5);
            gaugeVR.Limits = [-limVR, limVR];
            gaugeVR.MajorTicks = linspace(-limVR, limVR, 5);
            gaugeVR.ScaleColors = [colors.voltage; colors.success; colors.warning; colors.danger];
            gaugeVR.ScaleColorLimits = [-limVR, -0.2*limVR; -0.2*limVR, 0.3*limVR; 0.3*limVR, 0.6*limVR; 0.6*limVR, limVR];
            gaugeVR.Value = max(-limVR, min(limVR, VR_sel));
            lblVRVal.Text = sprintf('Voltage Reg. (PF=%.2f %s): %+.2f%%', pf_eff, loadType, VR_sel);

            % --- Gorunum 1: Primer ve Sekonder Esdeger Devreleri Ciz ---
            drawEquivalentCircuit(axPriCirc, Rc_P, Xm_P, Req_P, Xeq_P, ...
                'V_1', 'I_1', 'a V_2', 'I_2 / a', ...
                'Equivalent Circuit Referred to Primary Side (HV)', colors.voltage, colors);

            drawEquivalentCircuit(axSecCirc, Rc_S, Xm_S, Req_S, Xeq_S, ...
                'V_1 / a', 'a I_1', 'V_2', 'I_2', ...
                'Equivalent Circuit Referred to Secondary Side (LV)', colors.success, colors);

            % --- Gorunum 2: Fazor Diyagramini Ciz ---
            dropScale = 1;
            if chk_ZoomDrops.Value
                dropScale = 6; % Kucuk gerilim dusumlerini net gormek icin 6 kat buyut
            end
            if strcmp(dd_PhasorSide.Value, 'Secondary (LV)')
                drawPhasor(axPhasor, V2, I2_vec_sel, Req_S, Xeq_S, pf_eff, loadType, ...
                    dropScale, 'V_2', 'I_2', 'V_1/a', colors);
            else
                drawPhasor(axPhasor, a*V2, I2_vec_sel/a, Req_P, Xeq_P, pf_eff, loadType, ...
                    dropScale, 'aV_2', 'I_2/a', 'V_1', colors);
            end

            % --- Gorunum 3: Verim ve Regulasyon Grafiklerini Ciz ---
            plotPerformanceCurves(axEff, axVR, S, V2, I2_rated, Req_S, Xeq_S, ...
                Pcore_nom, Pcu_fl, x_maxEff, pf_eff, loadType, Eff_sel, ...
                VR_08lag, VR_unity, VR_08lead, colors);

            % --- Gorunum 4: Sonuc Tablosunu Doldur ---
            tblResults.Data = {
                'Core Resistance (Rc)',       sprintf('%.2f Ω', Rc_P),     sprintf('%.2f Ω', Rc_S),     'Part (a) - Shunt Branch';
                'Mag. Reactance (Xm)',        sprintf('%.2f Ω', Xm_P),     sprintf('%.2f Ω', Xm_S),     'Part (a) - Shunt Branch';
                'Eq. Resistance (Req)',       sprintf('%.4f Ω', Req_P),    sprintf('%.4f Ω', Req_S),    'Part (a) - Series Branch';
                'Eq. Reactance (Xeq)',        sprintf('%.4f Ω', Xeq_P),    sprintf('%.4f Ω', Xeq_S),    'Part (a) - Series Branch';
                'Rated Current (I_rated)',    sprintf('%.3f A', I1_rated), sprintf('%.3f A', I2_rated), 'Full-load current';
                'VR at 0.8 PF Lagging',       sprintf('%+.2f %%', VR_08lag),  sprintf('%+.2f %%', VR_08lag),  'Part (b-1)';
                'VR at 1.0 PF (Unity)',       sprintf('%+.2f %%', VR_unity),  sprintf('%+.2f %%', VR_unity),  'Part (b-2)';
                'VR at 0.8 PF Leading',       sprintf('%+.2f %%', VR_08lead), sprintf('%+.2f %%', VR_08lead), 'Part (b-3)';
                sprintf('Efficiency (%.2f %s)', pf_eff, loadType), sprintf('%.2f %%', Eff_sel), sprintf('%.2f %%', Eff_sel), 'Part (c) - Rated Load';
                'Full-Load Copper Loss (Pcu)',sprintf('%.2f W', Pcu_fl),   sprintf('%.2f W', Pcu_fl),   'I_rated^2 * Req';
                'Core Loss at Load (Pcore)',  sprintf('%.2f W', Pcore_sel),sprintf('%.2f W', Pcore_sel),'|V1/a|^2 / Rc,S'
            };

            % Analiz basarili: lambayi yesil yap
            hasAnalyzed = true;
            statusLamp.Color = [0.20 0.82 0.45];
            lblStatus.Text = 'Analysis Ready';

        catch ME
            % Hata varsa lambayi kirmizi yap ve uyari penceresi ac
            statusLamp.Color = colors.danger;
            lblStatus.Text = 'Input Error';
            uialert(fig, ME.message, 'Input / Calculation Error');
        end
    end

    % RESET butonuna basilinca her seyi sifirla
    function clearAll()
        allFields = [edt_S, edt_V1, edt_V2, edt_Voc, edt_Ioc, edt_Poc, edt_Vsc, edt_Isc, edt_Psc, edt_PF];
        for k = 1:length(allFields)
            allFields(k).Value = '';
        end
        dd_TestSide.Value = 'Primary (HV)';
        dd_LoadType.Value = 'Lagging';
        edt_PF.Enable = 'on';
        hasAnalyzed = false;
        statusLamp.Color = [0.65 0.70 0.76];
        lblStatus.Text = 'Waiting Input';
        resetVisuals();
    end

    % Grafikleri, gostergeleri ve tabloyu baslangic durumuna getir
    function resetVisuals()
        txt_Ratio.Text  = '-';
        txt_MaxEff.Text = '-';
        txt_Pcore.Text  = '-';
        txt_Pcu.Text    = '-';

        gaugeEff.Value = 0;
        lblEffVal.Text = 'Efficiency (η): -';

        gaugeVR.Limits = [-10 10];
        gaugeVR.MajorTicks = [-10 -5 0 5 10];
        gaugeVR.ScaleColorLimits = [-10 -2; -2 3; 3 6; 6 10];
        gaugeVR.Value = 0;
        lblVRVal.Text = 'Voltage Reg. (VR): -';

        showPlaceholder(axPriCirc, 'Equivalent Circuit Referred to Primary Side (HV)', ...
            'Enter transformer parameters above and click ANALYZE', colors.voltage, colors);
        showPlaceholder(axSecCirc, 'Equivalent Circuit Referred to Secondary Side (LV)', ...
            'Enter transformer parameters above and click ANALYZE', colors.success, colors);

        cla(axPhasor);
        legend(axPhasor, 'off');
        title(axPhasor, 'Phasor Diagram (Waiting for Input)', 'Color', colors.muted, 'FontSize', 12.5);
        xlabel(axPhasor, 'Real Axis (V)', 'Color', colors.text);
        ylabel(axPhasor, 'Imaginary Axis (V)', 'Color', colors.text);

        cla(axEff);
        legend(axEff, 'off');
        title(axEff, 'Transformer Efficiency vs. Load Percentage', 'Color', colors.muted, 'FontSize', 12);
        xlabel(axEff, 'Load Percentage (% of Rated S)', 'Color', colors.text);
        ylabel(axEff, 'Efficiency η (%)', 'Color', colors.text);

        cla(axVR);
        legend(axVR, 'off');
        title(axVR, 'Voltage Regulation vs. Power Factor at Rated Load', 'Color', colors.muted, 'FontSize', 12);
        xlabel(axVR, 'Power Factor (Lagging  <--  Unity  -->  Leading)', 'Color', colors.text);
        ylabel(axVR, 'Voltage Regulation (%)', 'Color', colors.text);

        tblResults.Data = cell(0, 4);
    end

    % Pencere boyutu degistiginde 4 gorunum panelini alana tam oturt
    function resizeViews()
        if isempty(viewPanels) || ~isvalid(workspaceHost)
            return;
        end
        pos = workspaceHost.InnerPosition;
        w = max(100, pos(3));
        h = max(100, pos(4));
        for k = 1:length(viewPanels)
            if isvalid(viewPanels(k))
                viewPanels(k).Position = [1 1 w h];
            end
        end
    end

    % Secilen gorunum panelini goster, digerlerini gizle
    function switchView(idx)
        activeViewIdx = idx;
        resizeViews();
        for k = 1:length(viewPanels)
            if k == activeViewIdx
                viewPanels(k).Visible = 'on';
                navButtons(k).BackgroundColor = colors.navy;
                navButtons(k).FontColor = [1 1 1];
            else
                viewPanels(k).Visible = 'off';
                navButtons(k).BackgroundColor = colors.bg;
                navButtons(k).FontColor = colors.text;
            end
        end
        drawnow;
    end

    % Unity secilince guc faktoru kutusunu kilitle
    function onLoadTypeChanged()
        if strcmp(dd_LoadType.Value, 'Unity')
            edt_PF.Enable = 'off';
        else
            edt_PF.Enable = 'on';
        end
    end

    % Daha once analiz yapildiysa fazor ayari degisince grafigi yenile
    function refreshIfAnalyzed()
        if hasAnalyzed
            runAnalysis();
        end
    end

    % Metin kutusundaki degeri sayiya cevir ve hata kontrolu yap
    function val = parsePositiveInput(edt, fieldName)
        raw = strtrim(edt.Value);
        if isempty(raw)
            error('Please enter a value for "%s".', fieldName);
        end
        raw = strrep(raw, ',', '.'); % Virgul girildiyse noktaya cevir
        val = str2double(raw);
        if isnan(val) || ~isreal(val) || ~isfinite(val) || val <= 0
            error('"%s" must be a valid positive number.', fieldName);
        end
    end

    %% 8. CALISMA NOKTASI VE GERILIM REGULASYONU HESABI
    function [VR_pct, V_in_ref, I_vec] = calcOperatingPoint(V_out, I_mag, Req, Xeq, pfVal, lType)
        theta = acos(pfVal); % Guc faktoru acisi
        switch lType
            case 'Lagging'
                I_vec = I_mag * exp(-1j * theta); % Geri yukte aci negatif
            case 'Leading'
                I_vec = I_mag * exp(1j * theta);  % Ileri yukte aci pozitif
            otherwise
                I_vec = I_mag + 0j;               % Omik yukte aci sifir
        end
        V_in_ref = V_out + I_vec * (Req + 1j * Xeq);
        VR_pct   = ((abs(V_in_ref) - V_out) / V_out) * 100;
    end

    %% 9. ESDEGER DEVRE CIZIM FONKSIYONU
    function drawEquivalentCircuit(ax, Rc, Xm, Req, Xeq, lblVin, lblIin, lblVout, lblIout, titleTxt, accentClr, clr)
        cla(ax);
        hold(ax, 'on');

        wClr = clr.navy;    % Kablo rengi
        rClr = clr.warning; % Direnc rengi
        lClr = clr.voltage; % Bobin rengi

        yTop = 4.2; % Ust hat seviyesi
        yBot = 0.9; % Alt hat seviyesi

        % Giris uclari ve ana kablolar
        plot(ax, [1.2 4.3], [yTop yTop], 'Color', wClr, 'LineWidth', 2);
        plot(ax, [1.2 10.8], [yBot yBot], 'Color', wClr, 'LineWidth', 2);
        plot(ax, 1.2, yTop, 'o', 'MarkerSize', 7, 'MarkerEdgeColor', accentClr, 'MarkerFaceColor', clr.panel, 'LineWidth', 2);
        plot(ax, 1.2, yBot, 'o', 'MarkerSize', 7, 'MarkerEdgeColor', accentClr, 'MarkerFaceColor', clr.panel, 'LineWidth', 2);

        % Giris gerilim ve akim etiketleri
        text(ax, 0.65, (yTop+yBot)/2, lblVin, 'Color', accentClr, 'FontSize', 11, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
        text(ax, 1.2, yTop-0.35, '+', 'Color', accentClr, 'FontSize', 12, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
        text(ax, 1.2, yBot+0.35, '-', 'Color', accentClr, 'FontSize', 13, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
        quiver(ax, 1.5, yTop+0.35, 0.85, 0, 0, 'Color', clr.current, 'LineWidth', 2, 'MaxHeadSize', 0.8);
        text(ax, 1.9, yTop+0.68, lblIin, 'Color', clr.current, 'FontSize', 9.5, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');

        % Paralel Kol 1: Demir kayip direnci (Rc)
        xRc = 2.6;
        plot(ax, [xRc xRc], [yTop 3.35], 'Color', wClr, 'LineWidth', 1.8);
        drawResistorV(ax, xRc, 3.35, 1.75, 0.18, 4, rClr);
        plot(ax, [xRc xRc], [1.75 yBot], 'Color', wClr, 'LineWidth', 1.8);
        plot(ax, [xRc xRc], [yTop yBot], 'o', 'MarkerSize', 5, 'MarkerFaceColor', wClr, 'MarkerEdgeColor', wClr);
        text(ax, xRc-0.25, 2.55, sprintf('R_c\n%.1f \\Omega', Rc), ...
            'Color', rClr, 'FontSize', 9.5, 'FontWeight', 'bold', 'HorizontalAlignment', 'right');

        % Paralel Kol 2: Miknatislama reaktansi (jXm)
        xXm = 4.3;
        plot(ax, [xXm xXm], [yTop 3.35], 'Color', wClr, 'LineWidth', 1.8);
        drawInductorV(ax, xXm, 1.75, 3.35, 0.22, 4, lClr);
        plot(ax, [xXm xXm], [1.75 yBot], 'Color', wClr, 'LineWidth', 1.8);
        plot(ax, [xXm xXm], [yTop yBot], 'o', 'MarkerSize', 5, 'MarkerFaceColor', wClr, 'MarkerEdgeColor', wClr);
        text(ax, xXm+0.32, 2.55, sprintf('jX_m\nj%.1f \\Omega', Xm), ...
            'Color', lClr, 'FontSize', 9.5, 'FontWeight', 'bold', 'HorizontalAlignment', 'left');

        % Seri Kol: Esdeger direnc (Req) ve reaktans (jXeq)
        plot(ax, [4.3 5.5], [yTop yTop], 'Color', wClr, 'LineWidth', 2);
        drawResistorH(ax, 5.5, 7.1, yTop, 0.22, 4, rClr);
        text(ax, 6.3, yTop+0.58, sprintf('R_{eq} = %.3f \\Omega', Req), ...
            'Color', rClr, 'FontSize', 9.5, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');

        plot(ax, [7.1 7.8], [yTop yTop], 'Color', wClr, 'LineWidth', 2);
        drawInductorH(ax, 7.8, 9.4, yTop, 0.24, 4, lClr);
        text(ax, 8.6, yTop+0.58, sprintf('jX_{eq} = j%.3f \\Omega', Xeq), ...
            'Color', lClr, 'FontSize', 9.5, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');

        % Cikis uclari
        plot(ax, [9.4 10.8], [yTop yTop], 'Color', wClr, 'LineWidth', 2);
        plot(ax, 10.8, yTop, 'o', 'MarkerSize', 7, 'MarkerEdgeColor', accentClr, 'MarkerFaceColor', clr.panel, 'LineWidth', 2);
        plot(ax, 10.8, yBot, 'o', 'MarkerSize', 7, 'MarkerEdgeColor', accentClr, 'MarkerFaceColor', clr.panel, 'LineWidth', 2);

        % Cikis gerilim ve akim etiketleri
        text(ax, 11.45, (yTop+yBot)/2, lblVout, 'Color', accentClr, 'FontSize', 11, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
        text(ax, 10.8, yTop-0.35, '+', 'Color', accentClr, 'FontSize', 12, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
        text(ax, 10.8, yBot+0.35, '-', 'Color', accentClr, 'FontSize', 13, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
        quiver(ax, 9.7, yTop-0.45, 0.85, 0, 0, 'Color', clr.current, 'LineWidth', 2, 'MaxHeadSize', 0.8);
        text(ax, 10.1, yTop-0.82, lblIout, 'Color', clr.current, 'FontSize', 9.5, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');

        title(ax, titleTxt, 'Color', accentClr, 'FontSize', 11.5, 'FontWeight', 'bold');
        axis(ax, 'equal');
        xlim(ax, [0 12.1]);
        ylim(ax, [0.3 5.3]);
        hold(ax, 'off');
    end

    %% 10. FAZOR DIYAGRAMI CIZIM FONKSIYONU
    function drawPhasor(ax, Vref, Ivec, Req, Xeq, pfVal, lType, dropScale, lblVout, lblI, lblVin, clr)
        % Gercek fazor vektorlerini hesapla
        Vout_vec = Vref + 0j;
        VR_vec   = Ivec * Req;
        VX_vec   = 1j * Ivec * Xeq;
        Vin_vec  = Vout_vec + VR_vec + VX_vec;
        VR_pct   = ((abs(Vin_vec) - Vref) / Vref) * 100;

        % Ekranda net gorunmesi icin olceklenmis vektorler
        VR_vis  = VR_vec * dropScale;
        VX_vis  = VX_vec * dropScale;
        Vin_vis = Vout_vec + VR_vis + VX_vis;
        I_vis   = (Ivec / abs(Ivec)) * (0.55 * Vref);

        cla(ax);
        hold(ax, 'on');
        grid(ax, 'on');

        % Fazor oklarini uca uca ciz
        quiver(ax, 0, 0, real(Vout_vec), imag(Vout_vec), 0, ...
            'Color', clr.voltage, 'LineWidth', 2.6, 'MaxHeadSize', 0.14, ...
            'DisplayName', sprintf('%s = %.2f V \\angle 0.0^\\circ', lblVout, Vref));

        quiver(ax, 0, 0, real(I_vis), imag(I_vis), 0, ...
            'Color', clr.success, 'LineWidth', 2.0, 'LineStyle', '--', 'MaxHeadSize', 0.22, ...
            'DisplayName', sprintf('%s = %.2f A \\angle %.1f^\\circ', lblI, abs(Ivec), rad2deg(angle(Ivec))));

        quiver(ax, real(Vout_vec), imag(Vout_vec), real(VR_vis), imag(VR_vis), 0, ...
            'Color', clr.warning, 'LineWidth', 2.2, 'MaxHeadSize', 0.35, ...
            'DisplayName', sprintf('%s R_{eq} = %.2f V', lblI, abs(VR_vec)));

        pMid = Vout_vec + VR_vis;
        quiver(ax, real(pMid), imag(pMid), real(VX_vis), imag(VX_vis), 0, ...
            'Color', clr.purple, 'LineWidth', 2.2, 'MaxHeadSize', 0.35, ...
            'DisplayName', sprintf('j %s X_{eq} = %.2f V', lblI, abs(VX_vec)));

        quiver(ax, 0, 0, real(Vin_vis), imag(Vin_vis), 0, ...
            'Color', clr.danger, 'LineWidth', 2.6, 'MaxHeadSize', 0.14, ...
            'DisplayName', sprintf('%s = %.2f V \\angle %.2f^\\circ', lblVin, abs(Vin_vec), rad2deg(angle(Vin_vec))));

        % Oklarin disari tasmamasi icin eksen sinirlarini otomatik ayarla
        ptsX = [0, real(Vout_vec), real(I_vis), real(pMid), real(Vin_vis)];
        ptsY = [0, imag(Vout_vec), imag(I_vis), imag(pMid), imag(Vin_vis)];
        padX = max(15, 0.25 * (max(ptsX) - min(ptsX)));
        padY = max(15, 0.35 * max(abs(ptsY)) + 0.15 * Vref);

        axis(ax, 'equal');
        xlim(ax, [min(ptsX) - padX*0.5, max(ptsX) + padX]);
        ylim(ax, [min(ptsY) - padY, max(ptsY) + padY]);

        xlabel(ax, 'Real Axis (V)', 'Color', clr.text);
        ylabel(ax, 'Imaginary Axis (V)', 'Color', clr.text);
        title(ax, sprintf('Phasor Diagram (%s, PF = %.2f) | VR = %+.2f%% (Drops x%d)', ...
            lType, pfVal, VR_pct, dropScale), 'Color', clr.navy, 'FontSize', 12.5);

        lgd = legend(ax, 'Location', 'northwest');
        lgd.TextColor = clr.text;
        lgd.Color = clr.panel;
        lgd.EdgeColor = clr.border;
        hold(ax, 'off');
    end

    %% 11. PERFORMANS GRAFIKLERI (Verim ve Gerilim Regulasyonu)
    function plotPerformanceCurves(axE, axV, S, V2, I2_fl, Req_S, Xeq_S, ...
            Pcore_nom, Pcu_fl, x_max, pfSel, lTypeSel, EffSel, VR_lag, VR_uni, VR_lead, clr)

        % --- Sol Grafik: Yuk Oranina Gore Verim Egrisi ---
        x = linspace(0.05, 1.25, 200); % %5 ile %125 arasi yuk orani
        pfs = [1.0, 0.8, 0.6];
        cList = {clr.success, clr.voltage, clr.warning};

        cla(axE);
        hold(axE, 'on');
        grid(axE, 'on');

        minEffVal = 100;
        for k = 1:length(pfs)
            Pout_k = x * S * pfs(k);
            eff_k  = (Pout_k ./ (Pout_k + Pcore_nom + (x.^2) * Pcu_fl)) * 100;
            minEffVal = min(minEffVal, min(eff_k));
            plot(axE, x*100, eff_k, 'Color', cList{k}, 'LineWidth', 2.2, ...
                'DisplayName', sprintf('PF = %.1f', pfs(k)));
        end

        % Maksimum verim noktasini yildizla isaretle
        if x_max >= 0.05 && x_max <= 1.25
            Pout_m = x_max * S * pfSel;
            eff_max = (Pout_m / (Pout_m + Pcore_nom + (x_max^2) * Pcu_fl)) * 100;
            plot(axE, x_max*100, eff_max, 'p', 'MarkerSize', 11, ...
                'MarkerFaceColor', clr.purple, 'MarkerEdgeColor', clr.navy, ...
                'DisplayName', sprintf('Max η (%.1f%% load): %.2f%%', x_max*100, eff_max));
        end

        % Nominal yukteki secili verimi kirmizi noktayla isaretle
        plot(axE, 100, EffSel, 'o', 'MarkerSize', 8, ...
            'MarkerFaceColor', clr.danger, 'MarkerEdgeColor', clr.navy, ...
            'DisplayName', sprintf('Rated (PF=%.2f %s): %.2f%%', pfSel, lTypeSel, EffSel));

        xlabel(axE, 'Load Percentage (% of Rated S)', 'Color', clr.text);
        ylabel(axE, 'Efficiency η (%)', 'Color', clr.text);
        title(axE, 'Transformer Efficiency vs. Load Percentage', 'Color', clr.navy, 'FontSize', 11.5);
        xlim(axE, [5 125]);
        yMinEff = max(0, min(95, floor(minEffVal / 5) * 5));
        ylim(axE, [yMinEff, 100]);
        lgdE = legend(axE, 'Location', 'southeast');
        lgdE.TextColor = clr.text; lgdE.Color = clr.panel; lgdE.EdgeColor = clr.border;
        hold(axE, 'off');

        % --- Sag Grafik: Guc Faktorune Gore Gerilim Regulasyonu ---
        theta_deg = linspace(-acosd(0.2), acosd(0.2), 200);
        VR_curve  = zeros(size(theta_deg));
        for idx = 1:length(theta_deg)
            I_tmp = I2_fl * exp(1j * deg2rad(theta_deg(idx)));
            V1p_tmp = V2 + I_tmp * (Req_S + 1j * Xeq_S);
            VR_curve(idx) = ((abs(V1p_tmp) - V2) / V2) * 100;
        end

        cla(axV);
        hold(axV, 'on');
        grid(axV, 'on');
        yline(axV, 0, '--', 'Color', clr.muted, 'LineWidth', 1.2, 'HandleVisibility', 'off');
        plot(axV, theta_deg, VR_curve, 'Color', clr.voltage, 'LineWidth', 2.4, ...
            'DisplayName', 'VR Curve (Rated Load)');

        % 0.8 geri, 1.0 ve 0.8 ileri noktalarini grafikte goster
        ptAngles = [-acosd(0.8), 0, acosd(0.8)];
        ptVRs    = [VR_lag, VR_uni, VR_lead];
        plot(axV, ptAngles, ptVRs, 'o', 'MarkerSize', 8, ...
            'MarkerFaceColor', clr.warning, 'MarkerEdgeColor', clr.navy, ...
            'DisplayName', '0.8 Lag / 1.0 / 0.8 Lead');

        vrSpan = max(2, max(VR_curve) - min(VR_curve));
        for m = 1:3
            text(axV, ptAngles(m), ptVRs(m) + 0.08 * vrSpan, sprintf('%+.2f%%', ptVRs(m)), ...
                'Color', clr.warning, 'FontSize', 9.5, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
        end

        tickAng = [-acosd(0.2), -acosd(0.5), -acosd(0.8), 0, acosd(0.8), acosd(0.5), acosd(0.2)];
        axV.XTick = tickAng;
        axV.XTickLabel = {'0.2 Lag', '0.5 Lag', '0.8 Lag', '1.0', '0.8 Lead', '0.5 Lead', '0.2 Lead'};
        xlabel(axV, 'Power Factor (Lagging  <--  Unity  -->  Leading)', 'Color', clr.text);
        ylabel(axV, 'Voltage Regulation (%)', 'Color', clr.text);
        title(axV, 'Voltage Regulation vs. Power Factor at Rated Load', 'Color', clr.navy, 'FontSize', 11.5);
        xlim(axV, [min(theta_deg) max(theta_deg)]);
        lgdV = legend(axV, 'Location', 'northeast');
        lgdV.TextColor = clr.text; lgdV.Color = clr.panel; lgdV.EdgeColor = clr.border;
        hold(axV, 'off');
    end

    %% 12. YARDIMCI ARAYUZ VE SEMBOL CIZIM FONKSIYONLARI
    % Yazi etiketi olusturur
    function createLabel(parent, txt, row, col)
        lbl = uilabel(parent);
        lbl.Layout.Row = row;
        lbl.Layout.Column = col;
        lbl.Text = txt;
        lbl.FontColor = colors.text;
        lbl.FontSize = 11;
        lbl.FontWeight = 'bold';
        lbl.HorizontalAlignment = 'right';
    end

    % Bos veri giris kutusu olusturur
    function edt = createEmptyField(parent, row, col)
        edt = uieditfield(parent, 'text');
        edt.Layout.Row = row;
        edt.Layout.Column = col;
        edt.Value = '';
        edt.BackgroundColor = colors.input;
        edt.FontColor = colors.text;
        edt.FontSize = 11;
        edt.HorizontalAlignment = 'center';
    end

    % Buyuk sayili ozet kart olusturur
    function lblVal = createKPICard(parent, titleTxt, initVal, accentClr)
        card = uipanel(parent, 'BackgroundColor', colors.panel);
        g = uigridlayout(card, [2, 1]);
        g.RowHeight = {22, '1x'};
        g.Padding = [6 8 6 6];
        g.RowSpacing = 2;
        g.BackgroundColor = colors.panel;

        uilabel(g, 'Text', titleTxt, 'FontSize', 9.5, 'FontWeight', 'bold', ...
            'FontColor', colors.muted, 'HorizontalAlignment', 'center');

        lblVal = uilabel(g, 'Text', initVal, 'FontSize', 16, 'FontWeight', 'bold', ...
            'FontColor', accentClr, 'HorizontalAlignment', 'center');
    end

    % Analiz yapilmadan once bos ekranda bekleme yazisi gosterir
    function showPlaceholder(ax, titleTxt, msgTxt, accentClr, clr)
        cla(ax);
        xlim(ax, [0 10]);
        ylim(ax, [0 5]);
        text(ax, 5, 2.5, msgTxt, 'Color', clr.muted, 'FontSize', 11, ...
            'HorizontalAlignment', 'center', 'FontAngle', 'italic');
        title(ax, titleTxt, 'Color', accentClr, 'FontSize', 11.5, 'FontWeight', 'bold');
    end

    % Grafik eksenlerinin renklerini ayarlar
    function stylePlotAxes(ax, clr)
        ax.BackgroundColor = clr.panel;
        ax.Color = clr.plotBg;
        ax.XColor = clr.text;
        ax.YColor = clr.text;
        ax.GridColor = clr.border;
        ax.GridAlpha = 0.9;
        grid(ax, 'on');
    end

    % Devre cizim alanindaki eksen cizgilerini gizler
    function styleSchematicAxes(ax, clr)
        ax.BackgroundColor = clr.panel;
        ax.Color = clr.plotBg;
        ax.XColor = 'none';
        ax.YColor = 'none';
        ax.Toolbar.Visible = 'off';
    end

    % Yatay direnc sembolu cizer
    function drawResistorH(ax, x1, x2, y, amp, nPeaks, clr)
        xs = linspace(x1, x2, 2*nPeaks + 2);
        ys = y * ones(size(xs));
        for k = 2:(length(xs)-1)
            ys(k) = y + amp * (-1)^k;
        end
        plot(ax, xs, ys, 'Color', clr, 'LineWidth', 2.2);
    end

    % Dikey direnc sembolu cizer
    function drawResistorV(ax, x, y1, y2, amp, nPeaks, clr)
        ys = linspace(y1, y2, 2*nPeaks + 2);
        xs = x * ones(size(ys));
        for k = 2:(length(ys)-1)
            xs(k) = x + amp * (-1)^k;
        end
        plot(ax, xs, ys, 'Color', clr, 'LineWidth', 2.2);
    end

    % Yatay bobin sembolu cizer
    function drawInductorH(ax, x1, x2, y, radius, nLoops, clr)
        step = (x2 - x1) / nLoops;
        rx = step / 2;
        th = linspace(pi, 0, 24);
        for k = 1:nLoops
            xc = x1 + (k - 0.5) * step;
            plot(ax, xc + rx*cos(th), y + radius*sin(th), 'Color', clr, 'LineWidth', 2.2);
        end
    end

    % Dikey bobin sembolu cizer
    function drawInductorV(ax, x, y1, y2, radius, nLoops, clr)
        step = (y2 - y1) / nLoops;
        ry = step / 2;
        th = linspace(-pi/2, pi/2, 24);
        for k = 1:nLoops
            yc = y1 + (k - 0.5) * step;
            plot(ax, x + radius*cos(th), yc + ry*sin(th), 'Color', clr, 'LineWidth', 2.2);
        end
    end
end