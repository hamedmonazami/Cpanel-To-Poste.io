import requests
BASE_URL = "https://[YOUR DOMAIN]/admin/api/v1"
AUTH = ("USERNAME", "PASSWORD")
HEADERS = {"accept": "application/json"}
emails = []
with open("names.txt", "r", encoding="utf-8") as f:
    for line in f:
        line = line.strip()
        if not line:
            continue
        name, username, password = [x.strip() for x in line.split(",")]
        emails.append((name, username, password))

with open("result.txt", "w", encoding="utf-8") as result_file:
    for name, username, password in emails:
        try:
            response = requests.post(
                f"{BASE_URL}/boxes",
                auth=AUTH,
                headers=HEADERS,
                json={
                    "name": name,
                    "email": username,
                    "passwordPlaintext": password
                },
    verify=False,
    timeout=30
            )
            log_line = f"{username} | {response.status_code} | {response.text}\n"
            print(log_line.strip())
            result_file.write(log_line)

        except Exception as e:
            error_line = f"{username} | ERROR | {str(e)}\n"
            print(error_line.strip())
            result_file.write(error_line)


            
