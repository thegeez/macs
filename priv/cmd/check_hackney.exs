method = :get
url = "https://spotlightboard.com"
headers = []
payload = ""
options = []

gogo = fn -> 
  :hackney.request(method, url, headers, payload, options)
end

