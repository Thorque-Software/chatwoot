require 'rails_helper'

RSpec.describe Arroyo::BackfillAttachmentFilenamesService do
  let(:account) { create(:account) }
  let(:conversation) { create(:conversation, account: account) }
  let(:message) { create(:message, account: account, conversation: conversation) }
  let(:blob) do
    ActiveStorage::Blob.create_and_upload!(
      io: StringIO.new('fake spreadsheet'),
      filename: "INSUMOS_ODONTOLOGICOS2027.xlsx;filename*=utf-8''INSUMOS_ODONTOLOGICOS2027.xlsx",
      content_type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
    )
  end
  let!(:attachment) do
    message.attachments.create!(
      account_id: account.id,
      file_type: :file,
      extension: "xlsx;filename*=utf-8''INSUMOS_ODONTOLOGICOS2027.xlsx"
    ).tap { |record| record.file.attach(blob) }
  end

  it 'previews malformed attachments without changing them' do
    result = described_class.new.perform

    expect(result).to eq({ blobs: 1, attachments: 1 })
    expect(blob.reload.filename.to_s).to include('filename*=')
    expect(attachment.reload.extension).to include('filename*=')
  end

  it 'cleans blob filenames and attachment extensions when applied' do
    result = described_class.new(apply: true).perform

    expect(result).to eq({ blobs: 1, attachments: 1 })
    expect(blob.reload.filename.to_s).to eq('INSUMOS_ODONTOLOGICOS2027.xlsx')
    expect(attachment.reload.extension).to eq('xlsx')
  end

  it 'is idempotent' do
    described_class.new(apply: true).perform

    expect(described_class.new(apply: true).perform).to eq({ blobs: 0, attachments: 0 })
  end
end
