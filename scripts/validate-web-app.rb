# frozen_string_literal: true

require "json"
require "open3"
require "yaml"

root = File.expand_path("..", __dir__)
entry = YAML.safe_load_file(File.join(root, "catalog.yaml")).fetch("bundled_charts").find { |item| item["id"] == "web-app" }
chart = File.join(root, entry.fetch("path"))
values = YAML.safe_load_file(File.join(chart, "../examples/internal-values.yaml"))

def render(chart, values, valid: true)
  output, error, status = Open3.capture3("helm", "template", "demo", chart, "-n", "team", "-f", "-", stdin_data: JSON.generate(values))
  raise "Unexpected Helm result: #{error}" unless status.success? == valid
  return unless valid

  YAML.load_stream(output).compact.to_h { |doc| [doc.fetch("kind"), doc] }
end

abort "Helm lint failed" unless system("helm", "lint", chart, "-f", File.join(chart, "../examples/internal-values.yaml"))
internal = render(chart, values)
raise unless internal.keys.sort == %w[Deployment Service]
service = internal.fetch("Service")
raise unless service.dig("spec", "type") == "ClusterIP" && service.dig("spec", "ports", 0, "port") == 8080
raise unless service.dig("spec", "selector") == internal.dig("Deployment", "spec", "selector", "matchLabels")

digest = "sha256:#{'a' * 64}"
settings = values.merge(
  "image" => { "repository" => "registry.example.com:5000/team/app", "digest" => digest },
  "replicaCount" => 2,
  "imagePullSecrets" => ["pull"],
  "env" => {
    "ENABLED" => "true",
    "DB_URL" => { "secretKeyRef" => { "name" => "db", "key" => "url" } },
    "REGION" => { "configMapKeyRef" => { "name" => "settings", "key" => "region" } }
  },
  "route" => { "gateway" => "edge", "namespace" => "gateway", "hostname" => "demo.example.org" }
)
public_app = render(chart, settings)
raise unless public_app.keys.sort == %w[Deployment HTTPRoute Service]
raise unless public_app.fetch("Service") == service && public_app.values.all? { |doc| doc.dig("metadata", "namespace") == "team" }
route = public_app.fetch("HTTPRoute").fetch("spec")
raise unless route.dig("parentRefs", 0, "sectionName") == "https" && route.dig("rules", 0, "backendRefs", 0, "port") == 8080
pod = public_app.dig("Deployment", "spec", "template", "spec")
raise unless pod["imagePullSecrets"] == [{ "name" => "pull" }]
container = pod.fetch("containers").first
raise unless container["image"] == "registry.example.com:5000/team/app@#{digest}"
raise unless container.fetch("env").to_h { |v| [v["name"], v["valueFrom"] || v["value"]] } == settings["env"]
raise unless render(chart, values) == internal

volume = { "existingClaim" => "demo-files", "mountPath" => "/data" }
stateful = render(chart, values.merge("storage" => volume))
raise unless stateful.dig("Deployment", "spec", "strategy", "type") == "Recreate"
[
  { "image" => {} },
  { "image" => values["image"].merge("tag" => "latest") },
  { "image" => values["image"].merge("digest" => digest) },
  { "containerPort" => 0 }, { "servicePort" => 65_536 }, { "imagePullSecrets" => ["pull", "pull"] },
  { "env" => { "BAD KEY" => "test" } },
  { "env" => { "TOKEN" => { "secretKeyRef" => { "name" => "db" } } } },
  { "env" => { "TOKEN" => { "secretKeyRef" => { "name" => "db", "key" => "pass" }, "value" => "bad" } } },
  { "replicaCount" => 2, "storage" => volume },
  { "route" => { "hostname" => "demo.example.org" } }
].each { |invalid| render(chart, values.merge(invalid), valid: false) }
puts "Validated web-app internal and HTTPS services, environment references, storage and invalid inputs."
