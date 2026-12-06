"""本机假大模型：只用来核对 App 的请求链路、流式与解读排版，不参与任何算法。

用法：
    python3 tools/dev/mock_llm.py
    # 另开一个窗口，用调试参数启动 App：
    xcrun simctl launch <设备> com.ashy.qigua -seedbirth -seedai -autocast -autogenerate

收到的请求体会落在 /tmp/mock-request.json，可以直接核对事实包里有没有生辰。

按约定可以复现几类典型故障（用来核对 App 的错误文案）：
    Authorization: Bearer bad-key   → 401 Key 无效
    model: no-such-model            → 404 模型名不对
    model: empty-account            → 429 余额不足
"""

import json
import time
from http.server import BaseHTTPRequestHandler, HTTPServer

REPLY = """一句话定调：这件事现在推不动，先停手比硬推划算。
为什么是这个结果：你起课时辰落「留连」，五行属木，是停住、缠住的意思；卦面上是本卦「艮为山」静止不动，五爻一动变「风山渐」，说的是要一步步来。三条线里，小六壬看势、梅花看体用、纳甲看用神，方向都指向同一件事——现在不是发力的时候。
你现在走到哪一段：你虚岁 37，落在大限田宅宫这十年，主星天机、巨门。这一课所问之事不在大限正位上，说明它不是这十年的主线，是支线。也就是说退一步不会有实际损失。
具体怎么做：这两天先把已经投进去的部分停下来，别再追加钱和精力；把和对方的说法、账目落成文字留个凭证；十月七日寅日前后再谈一次，把要什么先想清楚再开口。
一句提醒：这一课给的是眼下的势，不是判决书，事情怎么走还看你手上怎么做。"""


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    # ---- 故障复现 ----

    def fail(self, code, kind, message):
        payload = json.dumps({"error": {"message": message, "type": kind}}).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)

    def guard(self, body, authorization):
        key = (authorization or "").replace("Bearer ", "").strip()
        model = str(body.get("model", ""))
        if key == "bad-key":
            self.fail(401, "invalid_api_key", "Incorrect API key provided.")
            return False
        if model == "no-such-model":
            self.fail(404, "model_not_found", "The model `no-such-model` does not exist.")
            return False
        if model == "empty-account":
            self.fail(429, "insufficient_quota",
                      "You exceeded your current quota, please check your plan and billing details.")
            return False
        return True

    # ---- 正常返回 ----

    def do_POST(self):
        length = int(self.headers.get("Content-Length", 0))
        raw = self.rfile.read(length).decode("utf-8", "replace")
        body = json.loads(raw) if raw else {}
        authorization = self.headers.get("Authorization")

        with open("/tmp/mock-request.json", "w") as f:
            f.write(json.dumps({"path": self.path, "authorization": authorization, "body": body},
                               ensure_ascii=False, indent=2))

        if not self.guard(body, authorization):
            return

        if body.get("stream"):
            self.stream_reply()
        else:
            self.whole_reply()

    def whole_reply(self):
        payload = json.dumps({
            "id": "mock",
            "object": "chat.completion",
            "model": "mock-model",
            "choices": [{"index": 0,
                         "message": {"role": "assistant", "content": REPLY},
                         "finish_reason": "stop"}],
        }).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)

    def stream_reply(self):
        """按 SSE 一小段一小段发，让 App 的打字机效果看得见"""
        self.send_response(200)
        self.send_header("Content-Type", "text/event-stream")
        self.send_header("Cache-Control", "no-cache")
        self.send_header("Transfer-Encoding", "chunked")
        self.end_headers()

        for i in range(0, len(REPLY), 6):
            chunk = {"id": "mock", "object": "chat.completion.chunk", "model": "mock-model",
                     "choices": [{"index": 0, "delta": {"content": REPLY[i:i + 6]}}]}
            self.write_chunk("data: " + json.dumps(chunk, ensure_ascii=False) + "\n\n")
            time.sleep(0.015)

        self.write_chunk("data: [DONE]\n\n")
        self.wfile.write(b"0\r\n\r\n")
        self.wfile.flush()

    def write_chunk(self, text):
        payload = text.encode()
        self.wfile.write(b"%x\r\n" % len(payload) + payload + b"\r\n")
        self.wfile.flush()

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    HTTPServer(("127.0.0.1", 8765), Handler).serve_forever()
