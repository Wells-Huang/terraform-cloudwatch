# Terraform CloudWatch & Lambda Alert Demo

這個專案展示如何使用 Terraform 部署一個完整的 AWS 監控流程：從 EC2 產生負載 -> CloudWatch 收集指標 -> 觸發 Alarm -> 透過 SNS 通知 Lambda -> 最後發送訊息到 Discord。

## 📂 檔案說明

| 檔案名稱 | 說明 |
|---|---|
| `cloudwatch.tf` | 定義 CloudWatch Dashboard (顯示 CPU/Mem/Disk) 與 Metric Alarm (CPU > 70%)。 |
| `ec2.tf` | 建立 EC2 實例，並透過 User Data 安裝 CloudWatch Agent 與 `stress` 壓力測試工具。 |
| `iam.tf` | 設定 IAM 角色與權限，允許 EC2 寫入 Metrics 以及 Lambda 被 SNS 觸發。 |
| `lambda.tf` | 定義 Lambda 函數 (`cloudwatch-to-discord`)、SNS Topic 以及 Lambda 與 SNS 的訂閱關係。 |
| `lambda/index.js` | Lambda 的程式碼邏輯，負責解析 SNS 訊息並轉發 POST 請求給 Discord Webhook。 |
| `vpc.tf` | 建立 VPC、Subnet、Internet Gateway 與 Route Table，提供基礎網路環境。 |
| `provider.tf` | 設定 AWS Provider 與區域 (Region)。 |
| `variables.tf` | 定義專案變數，例如 `aws_region` 或 `discord_webhook_url`。 |

## 🔄 執行流程圖

```mermaid
graph TD
    User["User / Stress Tool"] -- "Generates High CPU Load" --> EC2[("EC2 Instance")]
    EC2 -- "Pushes Metrics (Agent)" --> CW_Metric["CloudWatch Metrics"]
    CW_Metric -- "Monitors (Threshold > 70%)" --> CW_Alarm["CloudWatch Alarm"]
    CW_Alarm -- "Triggers (In Alarm)" --> SNS["SNS Topic"]
    SNS -- "Invokes" --> Lambda["Lambda Function"]
    Lambda -- "POST Webhook" --> Discord["Discord Channel"]
    
    subgraph AWS Cloud
    EC2
    CW_Metric
    CW_Alarm
    SNS
    Lambda
    end
```

## 🚀 執行步驟

### 1. 初始化 Terraform
下載必要的 Provider plugin。
```bash
terraform init
```

### 2. 部署基礎設施
檢視將要建立的資源並確認部署。
```bash
terraform apply
# 輸入 yes 確認
```

### 3. 用戶端測試 (觸發警報)
使用 AWS Systems Manager (SSM) 連線到 EC2 並執行壓力測試腳本。

1.  登入 AWS Console，前往 **EC2** 頁面。
2.  選取建立的 Instance，點擊 **Connect** -> **Session Manager** -> **Connect**。
3.  在終端機執行預先準備好的腳本：
    ```bash
    /home/ec2-user/stress_cpu.sh
    ```
    *(或者手動執行 `stress --cpu 2 --timeout 300`)*
4.  腳本將會讓 CPU 使用率達到 100% 並持續 5 分鐘。

### 4. 驗證結果
*   **CloudWatch Dashboard**: 觀察 "CloudWatch-Demo-Dashboard"，CPU 圖表應飆升至近 100%。
*   **Discord**: 檢查您的 Discord 頻道，應會收到來自 Lambda 的警告通知。

### 5. 清除資源
測試完畢後，請務必銷毀資源以免產生額外費用。
```bash
terraform destroy
# 輸入 yes 確認
```
