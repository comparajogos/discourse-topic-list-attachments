# frozen_string_literal: true

module ::DiscourseTopicListAttachments
  # Sets Topic#list_attachments for the topics carrying one of the configured tags, in two queries per list:
  # the matching topic ids, then every non-image upload referenced by their first posts.
  class Preloader
    def self.call(topics)
      tag_names = SiteSetting.topic_list_attachments_tags.split("|").map(&:downcase)
      return if topics.blank? || tag_names.empty?

      tagged_ids =
        TopicTag
          .joins(:tag)
          .where(topic_id: topics.map(&:id))
          .where("lower(tags.name) IN (?)", tag_names)
          .distinct
          .pluck(:topic_id)
          .to_set
      return if tagged_ids.empty?

      rows =
        UploadReference
          .joins("INNER JOIN posts ON posts.id = upload_references.target_id")
          .joins(:upload)
          .where(target_type: "Post")
          .where(posts: { topic_id: tagged_ids.to_a, post_number: 1 })
          .order("upload_references.id")
          .pluck(
            "posts.topic_id",
            "uploads.sha1",
            "uploads.extension",
            "uploads.original_filename",
            "uploads.filesize",
          )

      by_topic = Hash.new { |hash, key| hash[key] = [] }
      rows.each do |topic_id, sha1, extension, original_filename, filesize|
        next if FileHelper.is_supported_image?(original_filename)
        by_topic[topic_id] << {
          short_url: "upload://#{Upload.base62_sha1(sha1)}#{".#{extension}" if extension.present?}",
          original_filename: original_filename,
          extension: extension,
          filesize: filesize,
        }
      end

      topics.each do |topic|
        topic.list_attachments = by_topic[topic.id] if tagged_ids.include?(topic.id)
      end
    end
  end
end
