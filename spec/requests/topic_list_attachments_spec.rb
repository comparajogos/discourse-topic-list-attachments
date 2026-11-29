# frozen_string_literal: true

RSpec.describe "Topic list attachments" do
  fab!(:file_tag) { Fabricate(:tag, name: "file") }
  fab!(:other_tag) { Fabricate(:tag, name: "other") }

  def file_topic(tags:, uploads:)
    topic = Fabricate(:topic, tags: tags)
    post =
      Fabricate(
        :post,
        topic: topic,
        raw:
          uploads
            .map do |upload|
              if FileHelper.is_supported_image?(upload.original_filename)
                "![image](#{upload.short_url})"
              else
                "[#{upload.original_filename}|attachment](#{upload.short_url})"
              end
            end
            .join("\n"),
      )
    UploadReference.ensure_exist!(upload_ids: uploads.map(&:id), target: post)
    topic
  end

  def list_item(topic_id, path: "/tag/file.json")
    get path
    expect(response.status).to eq(200)
    response.parsed_body["topic_list"]["topics"].find { |t| t["id"] == topic_id }
  end

  before do
    enable_current_plugin
    SiteSetting.tagging_enabled = true
    SiteSetting.topic_list_attachments_enabled = true
    SiteSetting.authorized_extensions = "pdf|zip|png|jpg"
  end

  let!(:pdf) do
    Fabricate(:upload, original_filename: "Rules.pdf", extension: "pdf", filesize: 2048)
  end
  let!(:zip) do
    Fabricate(:upload, original_filename: "Cards.zip", extension: "zip", filesize: 4096)
  end
  let!(:image) { Fabricate(:image_upload) }

  it "lists the first post's files, in order, without images" do
    topic = file_topic(tags: [file_tag], uploads: [pdf, image, zip])

    expect(list_item(topic.id)["attachments"]).to eq(
      [
        {
          "short_url" => pdf.short_url,
          "original_filename" => "Rules.pdf",
          "extension" => "pdf",
          "filesize" => 2048,
        },
        {
          "short_url" => zip.short_url,
          "original_filename" => "Cards.zip",
          "extension" => "zip",
          "filesize" => 4096,
        },
      ],
    )
  end

  it "ignores files in replies" do
    topic = file_topic(tags: [file_tag], uploads: [pdf])
    reply = Fabricate(:post, topic: topic, raw: "[Cards.zip|attachment](#{zip.short_url})")
    UploadReference.ensure_exist!(upload_ids: [zip.id], target: reply)

    expect(list_item(topic.id)["attachments"].map { |a| a["original_filename"] }).to eq(
      ["Rules.pdf"],
    )
  end

  it "returns an empty list for tagged topics without files" do
    topic = file_topic(tags: [file_tag], uploads: [image])

    expect(list_item(topic.id)["attachments"]).to eq([])
  end

  it "leaves topics without a configured tag unchanged" do
    topic = file_topic(tags: [other_tag], uploads: [pdf])

    expect(list_item(topic.id, path: "/tag/other.json")).not_to have_key("attachments")
  end

  it "uses the configured tags" do
    SiteSetting.topic_list_attachments_tags = "other"
    topic = file_topic(tags: [other_tag], uploads: [pdf])

    expect(list_item(topic.id, path: "/tag/other.json")["attachments"].size).to eq(1)
  end

  it "does nothing when disabled" do
    SiteSetting.topic_list_attachments_enabled = false
    topic = file_topic(tags: [file_tag], uploads: [pdf])

    expect(list_item(topic.id)).not_to have_key("attachments")
  end

  it "does not add queries per topic" do
    file_topic(tags: [file_tag], uploads: [pdf])
    get "/tag/file.json"
    one = track_sql_queries { get "/tag/file.json" }.size

    3.times { file_topic(tags: [file_tag], uploads: [pdf, zip]) }
    get "/tag/file.json"
    four = track_sql_queries { get "/tag/file.json" }.size

    expect(four).to eq(one)
  end
end
