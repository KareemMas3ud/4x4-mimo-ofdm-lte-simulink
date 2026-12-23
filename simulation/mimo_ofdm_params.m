function P = mimo_ofdm_params(modIdx, chanIdx, snrDB, nFrames)

if nargin < 1 || isempty(modIdx),  modIdx  = 2;    end
if nargin < 2 || isempty(chanIdx), chanIdx = 4;    end
if nargin < 3 || isempty(snrDB),   snrDB   = 12.1; end
if nargin < 4 || isempty(nFrames), nFrames = 2;    end

modNames  = {'QPSK', '16QAM', '64QAM'};
qmList    = [2, 4, 6];
itbsList  = [9, 15, 24];
chanNames = {'AWGN', 'Flat Static MIMO', 'EPA 0Hz', 'EPA 5Hz', 'EVA 5Hz', 'EVA 70Hz'};

validateattributes(modIdx,  {'numeric'}, {'scalar','integer','>=',1,'<=',3});
validateattributes(chanIdx, {'numeric'}, {'scalar','integer','>=',1,'<=',6});

P.ModIndex  = double(modIdx);
P.ModName   = modNames{modIdx};
P.Qm        = qmList(modIdx);
P.ChanIndex = double(chanIdx);
P.ChanName  = chanNames{chanIdx};

enb = struct();
enb.NDLRB         = 25;
enb.CellRefP      = 4;
enb.NCellID       = 10;
enb.CyclicPrefix  = 'Normal';
enb.CFI           = 2;
enb.PHICHDuration = 'Normal';
enb.Ng            = 'Sixth';
enb.DuplexMode    = 'FDD';
enb.NSubframe     = 0;
P.enb = enb;

pdsch = struct();
pdsch.TxScheme   = 'SpatialMux';
pdsch.NLayers    = 4;
pdsch.Modulation = {P.ModName, P.ModName};
pdsch.RNTI       = 1;
pdsch.PRBSet     = (0:24).';
pdsch.PMISet     = 0;
pdsch.RV         = 0;
pdsch.CSI        = 'On';
pdsch.NSoftbits  = 0;
P.pdsch = pdsch;

cec = struct();
cec.PilotAverage  = 'UserDefined';
cec.FreqWindow    = 15;
cec.TimeWindow    = 9;
cec.InterpType    = 'Cubic';
cec.InterpWindow  = 'Centred';
cec.InterpWinSize = 3;
P.cec = cec;

P.ITBS = itbsList(modIdx);
P.TBS  = double(lteTBS(50, P.ITBS));
P.MaxRatePerCW_Mbps = P.TBS / 1e3;
P.TurboIterations   = 5;

persistent cachedModG
if isempty(cachedModG)
    cachedModG = cell(1, 3);
end
if isempty(cachedModG{modIdx})
    Gsf  = zeros(10, 2);
    GdSf = zeros(10, 1);
    for sf = 0:9
        enbTmp = enb;
        enbTmp.NSubframe = sf;
        [~, info] = ltePDSCHIndices(enbTmp, pdsch, pdsch.PRBSet);
        Gsf(sf+1, :) = double(info.G(:).');
        GdSf(sf+1)   = double(info.Gd);
    end
    cachedModG{modIdx} = struct('Gsf', Gsf, 'GdSf', GdSf);
else
    Gsf  = cachedModG{modIdx}.Gsf;
    GdSf = cachedModG{modIdx}.GdSf;
end
P.Gsf   = Gsf;
P.GdSf  = GdSf;
P.Gmax  = max(Gsf(:));
P.GdMax = max(GdSf);

B = P.TBS + 24;
if B > 6144
    C = ceil(B / (6144 - 24));
else
    C = 1;
end
P.NumCodeBlocks = C;
P.CodeRate = (P.TBS + 24 + 24 * C) ./ Gsf(:, 1);
assert(all(P.CodeRate <= 0.93), 'Effective code rate exceeds 0.93!');

ofdmInfo = lteOFDMInfo(enb);
P.Nfft       = double(ofdmInfo.Nfft);
P.SampleRate = double(ofdmInfo.SamplingRate);
P.NSampSf    = 7680;
P.NScat      = 1200;

P.SNRdB    = double(snrDB);
P.N0       = 1 / (sqrt(2 * enb.CellRefP * P.Nfft) * 10^(P.SNRdB / 20));
P.NoiseVar = 2 * (P.N0 ^ 2);

P.NFrames        = double(nFrames);
P.NSubframes     = 10 * P.NFrames;
P.StopTime       = (P.NSubframes - 1) * 1e-3;
P.DataSeed1      = 11;
P.DataSeed2      = 12;
P.NoiseSeed      = 21;
P.FadingBaseSeed = 1000;

if chanIdx == 1
    P.chcfg = struct([]);
else
    chcfg = struct();
    chcfg.Seed               = P.FadingBaseSeed;
    chcfg.NRxAnts            = 4;
    chcfg.MIMOCorrelation    = 'Low';
    chcfg.InitTime           = 0;
    chcfg.NTerms             = 16;
    chcfg.ModelType          = 'GMEDS';
    chcfg.InitPhase          = 'Random';
    chcfg.NormalizePathGains = 'On';
    chcfg.NormalizeTxAnts    = 'On';
    chcfg.SamplingRate       = P.SampleRate;
    switch chanIdx
        case 2
            chcfg.DelayProfile      = 'Custom';
            chcfg.PathDelays        = 0;
            chcfg.AveragePathGaindB = 0;
            chcfg.DopplerFreq       = 0;
        case 3
            chcfg.DelayProfile = 'EPA';
            chcfg.DopplerFreq  = 0;
        case 4
            chcfg.DelayProfile = 'EPA';
            chcfg.DopplerFreq  = 5;
        case 5
            chcfg.DelayProfile = 'EVA';
            chcfg.DopplerFreq  = 5;
        case 6
            chcfg.DelayProfile = 'EVA';
            chcfg.DopplerFreq  = 70;
    end
    P.chcfg = chcfg;
end
end
