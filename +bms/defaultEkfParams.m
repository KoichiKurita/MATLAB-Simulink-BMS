function ekf = defaultEkfParams()
%DEFAULTEKFPARAMS SOC推定EKFの既定パラメータを返す
%
%   フィールド:
%     X0  初期状態推定 [SOC; V1; V2]（真値0.9に対し、わざと0.7から開始）
%     P0  初期誤差共分散
%     Q   プロセスノイズ共分散
%     R   観測ノイズ分散 [V^2]（電圧センサー誤差 5 mV 相当）

    ekf.X0 = [0.7; 0; 0];
    ekf.P0 = diag([0.2^2, 1e-4, 1e-4]);
    ekf.Q  = diag([1e-10, 1e-7, 1e-7]);
    ekf.R  = 0.005^2;
end
