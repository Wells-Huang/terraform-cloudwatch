const https = require('https');
const url = require('url');

exports.handler = async (event) => {
    console.log("Received event:", JSON.stringify(event, null, 2));

    const webhookUrl = process.env.DISCORD_WEBHOOK_URL;
    if (!webhookUrl) {
        throw new Error("DISCORD_WEBHOOK_URL is not set");
    }

    // Parse SNS message
    const message = event.Records[0].Sns.Message;
    const parsedMessage = JSON.parse(message);
    
    // Construct Discord payload
    const discordPayload = {
        content: `**CloudWatch Alarm Triggered!**\n\n**Alarm Name:** ${parsedMessage.AlarmName}\n**Reason:** ${parsedMessage.NewStateReason}\n**State Change:** ${parsedMessage.OldStateValue} -> ${parsedMessage.NewStateValue}\n**Time:** ${parsedMessage.StateChangeTime}`
    };

    const parsedUrl = url.parse(webhookUrl);
    const options = {
        hostname: parsedUrl.hostname,
        path: parsedUrl.path,
        method: 'POST',
        headers: {
            'Content-Type': 'application/json',
        }
    };

    return new Promise((resolve, reject) => {
        const req = https.request(options, (res) => {
            let responseBody = '';
            res.on('data', (chunk) => {
                responseBody += chunk;
            });
            res.on('end', () => {
                if (res.statusCode >= 200 && res.statusCode < 300) {
                    console.log("Notification sent successfully");
                    resolve(responseBody);
                } else {
                    console.error(`Failed to send notification: ${res.statusCode} ${responseBody}`);
                    reject(new Error(`StatusCode: ${res.statusCode}`));
                }
            });
        });

        req.on('error', (err) => {
            console.error("Request error:", err);
            reject(err);
        });

        req.write(JSON.stringify(discordPayload));
        req.end();
    });
};
