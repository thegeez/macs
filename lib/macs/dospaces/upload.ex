defmodule Macs.Dospaces.Upload do


  @dospaces_config Application.get_env(:macs, Macs.Dospaces.Upload)
  @spaces_access_key Keyword.fetch!(@dospaces_config, :spaces_access_key)
  @spaces_secret_key Keyword.fetch!(@dospaces_config, :spaces_secret_key)
  @spaces_region Keyword.fetch!(@dospaces_config, :spaces_region)
  @spaces_bucket_name Keyword.fetch!(@dospaces_config, :spaces_bucket_name)
  @spaces_storage_url Keyword.fetch!(@dospaces_config, :spaces_storage_url)
  @spaces_endpoint_url Keyword.fetch!(@dospaces_config, :spaces_endpoint_url)

  def s3_upload_request(redirect_root, redirect_path) do
    bucket_name = @spaces_bucket_name
    action_url = "https://#{ bucket_name }#{ @spaces_storage_url }" # https://tgznet.ams3.digitaloceanspaces.com

    bucket_path = "profile/"
    bucket_path_key = "#{ bucket_path }${filename}" # profile/${filename}, ${filename} is an s3 standard

    access_key_id = @spaces_access_key
    secret_access_key = @spaces_secret_key
    session_token = nil  # not needed for app -> do requests (is needed when running on aws lambda)

    ak_small = String.slice(access_key_id, 0, 5)
    sa_small = String.slice(secret_access_key, 0, 5)
    
    IO.puts("KEYS ak #{ ak_small } sa #{ sa_small }")
    
    date_dt = Timex.now()

    x_amz_date = amz_date_format(date_dt)

    x_amz_date_date_only = date_from_amz_date(x_amz_date)

    region = @spaces_region

    service = "s3"

    x_amz_credential = Enum.join([access_key_id,
                                  x_amz_date_date_only,
                                  region,
                                  service,
                                  "aws4_request"], "/")

    x_amz_algorithm = "AWS4-HMAC-SHA256"

    expiration = expiration_after_seconds(date_dt, 20 * 60)

    acl = "private"

    success_action_redirect = "#{redirect_root}#{ redirect_path}"

    policy = %{"expiration" => expiration, # "2015-12-30T12:00:00.000Z"
               "conditions" =>
                 [%{"bucket" => bucket_name},
                  ["starts-with", "$key", bucket_path],
                  %{"acl" => acl},
                  %{"success_action_redirect" => success_action_redirect},
                  ["starts-with", "$Content-Type", "image/"],
                  ["content-length-range", 1, 10485760],
                  %{"x-amz-credential" => x_amz_credential},
                  %{"x-amz-algorithm" => x_amz_algorithm},
                  %{"x-amz-date" => x_amz_date}]
              }
              # note if session-token is not nil, then also add condition: "x-amz-security-token" session-token

    {:ok, policy_json_enc} = Jason.encode(policy)

    policy_json_base64_enc = Base.encode64(policy_json_enc)

    signing_key = "AWS4#{secret_access_key}"
    |> hmac_sha256(x_amz_date_date_only)
    |> hmac_sha256(region)
    |> hmac_sha256(service)
    |> hmac_sha256("aws4_request")

    signature = hex_encode(hmac_sha256(signing_key, policy_json_base64_enc))

    %{action_url: action_url,
      key: bucket_path_key,
      acl: acl,
      success_action_redirect: success_action_redirect,
      x_amz_algorithm: x_amz_algorithm,
      x_amz_date: x_amz_date,
      x_amz_credential: x_amz_credential,
      policy: policy_json_base64_enc,
      x_amz_signature: signature
      } # note if session-token then include x-amz-security-token session-token
  end

  defp amz_date_format(date_dt) do
    # to "20200405T194220Z"
    {:ok, amz_date_str} = Timex.format(date_dt, "{YYYY}{0M}{0D}T{h24}{m}{s}Z")
    amz_date_str
  end

  defp date_from_amz_date(amz_date_str) do
    # from "20200405T194220Z" to "20200405"
    String.slice(amz_date_str, 0, 8)
  end

  defp expiration_after_seconds(date_dt, seconds) do
    # "2020-04-08T15:26:34.000Z"
    expiration_date_dt = Timex.shift(date_dt, seconds: seconds)
    {:ok, expiration_str} = Timex.format(expiration_date_dt, "{YYYY}-{0M}-{0D}T{h24}:{m}:{s}.000Z")
    expiration_str
  end

  defp hmac_sha256(key, data) do
    :crypto.mac(:hmac, :sha256, key, data)
  end

  defp hex_encode(data) do
    Base.encode16(data, case: :lower)
  end

  def picture_url(bucket, key) do
    "https://#{ bucket }#{ @spaces_storage_url }#{ key }"
  end
end
