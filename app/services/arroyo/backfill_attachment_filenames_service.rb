class Arroyo::BackfillAttachmentFilenamesService
  MALFORMED_SUFFIX = /\s*[;,\-]?\s*filename\*=.*\z/i

  def initialize(apply: false)
    @apply = apply
  end

  def perform
    result = { blobs: 0, attachments: 0 }
    ActiveStorage::Blob.where('filename ILIKE ?', '%filename*%').find_each do |blob|
      cleaned = clean_filename(blob.filename.to_s)
      next if cleaned.blank? || cleaned == blob.filename.to_s

      attachments = ActiveStorage::Attachment.where(blob_id: blob.id)
      result[:blobs] += 1
      result[:attachments] += attachments.count
      next unless @apply

      ActiveRecord::Base.transaction do
        blob.update!(filename: cleaned)
        attachments.find_each { |link| clean_attachment_extension(link, cleaned) }
      end
    end
    result
  end

  private

  def clean_filename(filename)
    filename.sub(MALFORMED_SUFFIX, '').strip
  end

  def clean_attachment_extension(link, filename)
    record = link.record
    return unless record.is_a?(Attachment)

    extension = File.extname(filename).delete_prefix('.').presence
    record.update!(extension: extension) if record.extension != extension
  end
end
