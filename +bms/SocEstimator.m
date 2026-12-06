classdef SocEstimator < handle
    %SOCESTIMATOR 拡張カルマンフィルタ（EKF）によるSOC推定器
    %   est = bms.SocEstimator() は既定パラメータで推定器を作成する。
    %
    %   使用例:
    %     est = bms.SocEstimator();
    %     soc = est.step(current, vMeas, tempC);     % 1ステップ
    %     out = est.run(currentVec, vMeasVec, tempVec); % 時系列を一括処理
    %
    %   See also bms.ekfStep, bms.defaultEkfParams

    properties (SetAccess = private)
        State      (3,1) double   % 事前推定 [SOC; V1; V2]
        Covariance (3,3) double   % 誤差共分散
    end

    properties (SetAccess = immutable)
        CellParams struct
        EkfParams  struct
    end

    methods
        function obj = SocEstimator(opts)
            arguments
                opts.CellParams (1,1) struct = bms.defaultCellParams()
                opts.EkfParams  (1,1) struct = bms.defaultEkfParams()
            end
            obj.CellParams = opts.CellParams;
            obj.EkfParams  = opts.EkfParams;
            obj.reset();
        end

        function [soc, vPred] = step(obj, current, vMeas, tempC)
            %STEP 1ステップ分の推定を行い、SOC推定値を返す
            arguments
                obj
                current (1,1) double {mustBeFinite}
                vMeas   (1,1) double {mustBeFinite}
                tempC   (1,1) double {mustBeFinite}
            end
            [obj.State, obj.Covariance, soc, vPred] = bms.ekfStep( ...
                obj.State, obj.Covariance, current, vMeas, tempC, ...
                obj.CellParams, obj.EkfParams);
        end

        function out = run(obj, current, vMeas, tempC)
            %RUN 時系列データを一括で推定する
            arguments
                obj
                current (:,1) double {mustBeFinite, mustBeNonempty}
                vMeas   (:,1) double {mustBeFinite, mustBeSameLength(vMeas, current)}
                tempC   (:,1) double {mustBeFinite, mustBeSameLength(tempC, current)}
            end
            n = numel(current);
            out.Time        = (0:n-1).' * obj.CellParams.Ts;
            out.Soc         = zeros(n, 1);
            out.SocStd      = zeros(n, 1);
            out.VoltagePred = zeros(n, 1);
            for k = 1:n
                [out.Soc(k), out.VoltagePred(k)] = obj.step(current(k), vMeas(k), tempC(k));
                out.SocStd(k) = obj.socStd();
            end
        end

        function s = socStd(obj)
            %SOCSTD SOC推定の標準偏差（推定の不確かさ）
            s = sqrt(obj.Covariance(1, 1));
        end

        function reset(obj)
            %RESET 推定器を初期状態に戻す
            obj.State      = obj.EkfParams.X0;
            obj.Covariance = obj.EkfParams.P0;
        end
    end
end

function mustBeSameLength(a, b)
    if numel(a) ~= numel(b)
        error("bms:SocEstimator:lengthMismatch", "入力の時系列は同じ長さにしてください。");
    end
end
