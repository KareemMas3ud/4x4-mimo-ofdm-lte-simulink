function [res, objs] = simulate_link_matlab(modIdx, chanIdx, snrDB, nFrames, softOneIsPos, objs)

if nargin < 5 || isempty(softOneIsPos)
    softOneIsPos = true;
end

P = mimo_ofdm_params(modIdx, chanIdx, snrDB, nFrames);

if nargin < 6 || isempty(objs) || objs.ModIndex ~= modIdx || objs.ChanIndex ~= chanIdx
    objs = struct();
    objs.ModIndex   = modIdx;
    objs.ChanIndex  = chanIdx;
    objs.tbCoder1   = TBChannelCoder('ModIndex', modIdx, 'CodewordIndex', 1);
    objs.tbCoder2   = TBChannelCoder('ModIndex', modIdx, 'CodewordIndex', 2);
    objs.symGen     = PDSCHSymbolGenerator('ModIndex', modIdx);
    objs.reMapper   = REMapperCRS('ModIndex', modIdx);
    objs.ofdmMod    = OFDMModulatorLTE();
    objs.fadingChan = MIMOFadingChannelLTE('ChanIndex', chanIdx);
    objs.ofdmDemod  = OFDMDemodulatorLTE();
    objs.chanEst    = ChannelEstimatorCRS();
    objs.pdschDec   = PDSCHDecoderMMSE('ModIndex', modIdx);
    objs.tbDec1     = TBChannelDecoder('ModIndex', modIdx, 'CodewordIndex', 1);
    objs.tbDec2     = TBChannelDecoder('ModIndex', modIdx, 'CodewordIndex', 2);
end

tbCoder1   = objs.tbCoder1;
tbCoder2   = objs.tbCoder2;
symGen     = objs.symGen;
reMapper   = objs.reMapper;
ofdmMod    = objs.ofdmMod;
fadingChan = objs.fadingChan; reset(fadingChan);
ofdmDemod  = objs.ofdmDemod;
chanEst    = objs.chanEst;
pdschDec   = objs.pdschDec;
tbDec1     = objs.tbDec1;
tbDec2     = objs.tbDec2;

rs1   = RandStream('mt19937ar', 'Seed', P.DataSeed1);
rs2   = RandStream('mt19937ar', 'Seed', P.DataSeed2);
rsN   = RandStream('mt19937ar', 'Seed', P.NoiseSeed + round(10 * snrDB));

rawErr1 = 0; rawBits1 = 0;
rawErr2 = 0; rawBits2 = 0;
codErr1 = 0; codBits1 = 0;
codErr2 = 0; codBits2 = 0;
blkErr1 = 0; blkErr2 = 0;

for sfAbs = 0:(P.NSubframes - 1)
    nS = mod(sfAbs, 10);

    tb1 = randi(rs1, [0 1], P.TBS, 1);
    tb2 = randi(rs2, [0 1], P.TBS, 1);
    crc1 = double(lteCRCEncode(tb1, '24A'));
    crc2 = double(lteCRCEncode(tb2, '24A'));

    [cw1, g1]    = tbCoder1(crc1, nS);
    [cw2, g2]    = tbCoder2(crc2, nS);
    [sym, gd, ~] = symGen(cw1, g1, cw2, g2, nS);
    txGrid       = reMapper(sym, gd, nS);
    txWave       = ofdmMod(txGrid);

    fadWave = fadingChan(txWave, nS);
    noise   = P.N0 * (randn(rsN, size(fadWave)) + 1i * randn(rsN, size(fadWave)));
    rxWave  = fadWave + noise;

    rxGrid = ofdmDemod(rxWave);
    [hest, noiseEst] = chanEst(rxGrid, nS);
    [soft1, g1Rx, soft2, g2Rx, ~, ~] = pdschDec(rxGrid, hest, noiseEst, nS);

    txCw1 = cw1(1:g1) > 0.5;
    txCw2 = cw2(1:g2) > 0.5;
    if softOneIsPos
        rxCw1 = soft1(1:g1Rx) > 0;
        rxCw2 = soft2(1:g2Rx) > 0;
    else
        rxCw1 = soft1(1:g1Rx) < 0;
        rxCw2 = soft2(1:g2Rx) < 0;
    end
    rawErr1  = rawErr1  + sum(txCw1 ~= rxCw1);
    rawBits1 = rawBits1 + g1;
    rawErr2  = rawErr2  + sum(txCw2 ~= rxCw2);
    rawBits2 = rawBits2 + g2;

    decCrc1 = tbDec1(soft1, g1Rx);
    decCrc2 = tbDec2(soft2, g2Rx);
    [rxTb1, err1] = lteCRCDecode(decCrc1, '24A');
    [rxTb2, err2] = lteCRCDecode(decCrc2, '24A');

    codErr1  = codErr1  + sum(tb1 ~= double(rxTb1));
    codBits1 = codBits1 + P.TBS;
    codErr2  = codErr2  + sum(tb2 ~= double(rxTb2));
    codBits2 = codBits2 + P.TBS;
    blkErr1  = blkErr1  + double(err1 ~= 0);
    blkErr2  = blkErr2  + double(err2 ~= 0);
end

res.ModIndex    = P.ModIndex;
res.ModName     = P.ModName;
res.ChanIndex   = P.ChanIndex;
res.ChanName    = P.ChanName;
res.SNRdB       = P.SNRdB;
res.NSubframes  = P.NSubframes;
res.RawBER_CW1  = rawErr1 / rawBits1;
res.RawBER_CW2  = rawErr2 / rawBits2;
res.RawBER      = (rawErr1 + rawErr2) / (rawBits1 + rawBits2);
res.CodedBER_CW1 = codErr1 / codBits1;
res.CodedBER_CW2 = codErr2 / codBits2;
res.CodedBER     = (codErr1 + codErr2) / (codBits1 + codBits2);
res.BLER_CW1     = blkErr1 / P.NSubframes;
res.BLER_CW2     = blkErr2 / P.NSubframes;
res.BLER         = (blkErr1 + blkErr2) / (2 * P.NSubframes);
res.NBitsRaw     = rawBits1 + rawBits2;
res.NBitsCoded   = codBits1 + codBits2;
res.MaxRatePerCW_Mbps = P.MaxRatePerCW_Mbps;
res.Throughput_Mbps   = ((P.NSubframes - blkErr1) * P.TBS + ...
                         (P.NSubframes - blkErr2) * P.TBS) / (P.NSubframes * 1e-3) / 1e6;
end
