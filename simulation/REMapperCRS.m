classdef REMapperCRS < matlab.System

    properties (Nontunable)
        ModIndex (1,1) double {mustBeMember(ModIndex,[1 2 3])} = 2
    end

    properties (Access = private)
        P
    end

    methods
        function obj = REMapperCRS(varargin)
            setProperties(obj, nargin, varargin{:});
        end
    end

    methods (Access = protected)
        function setupImpl(obj)
            obj.P = mimo_ofdm_params(obj.ModIndex, 1, 12.1, 1);
        end

        function grid = stepImpl(obj, symIn, gdIn, nS)
            sf = mod(round(double(nS)), 10);
            enb = obj.P.enb;
            enb.NSubframe = sf;

            grid = complex(lteDLResourceGrid(enb));
            gd = round(double(gdIn));
            ind = ltePDSCHIndices(enb, obj.P.pdsch, obj.P.pdsch.PRBSet);
            s = symIn(1:gd, :);
            grid(ind) = s(:);

            rsInd = lteCellRSIndices(enb, 0:3);
            rsSym = lteCellRS(enb, 0:3);
            grid(rsInd) = rsSym;
        end

        function num = getNumInputsImpl(~)
            num = 3;
        end

        function num = getNumOutputsImpl(~)
            num = 1;
        end

        function s1 = getOutputSizeImpl(~)
            s1 = [300, 14, 4];
        end

        function d1 = getOutputDataTypeImpl(~)
            d1 = 'double';
        end

        function c1 = isOutputComplexImpl(~)
            c1 = true;
        end

        function f1 = isOutputFixedSizeImpl(~)
            f1 = true;
        end

        function [n1, n2, n3] = getInputNamesImpl(~)
            n1 = 'sym'; n2 = 'Gd'; n3 = 'nS';
        end

        function n1 = getOutputNamesImpl(~)
            n1 = 'grid';
        end

        function icon = getIconImpl(~)
            icon = sprintf('RE Mapper\n+ 4-Port CRS');
        end
    end
end
