import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import { BrowserProvider, Contract } from 'ethers'

export const useBlockchainStore = defineStore('blockchain', () => {
  const provider = ref<BrowserProvider | null>(null)
  const signer = ref(null)
  const userAddress = ref('')
  const chainId = ref<number | null>(null)
  const isConnected = ref(false)
  const loading = ref(false)
  const error = ref(null)

  // Contract instances
  const timelineContract = ref(null)
  const uapcoinContract = ref(null)

  // Gas prices
  const gasPrice = ref('0')
  const estimatedGas = ref('0')

  /**
   * Initialize blockchain connection
   */
  async function initializeBlockchain(timelineAbi: any[], uapcoinAbi: any[], contractAddresses: any) {
    loading.value = true
    error.value = null

    try {
      // Connect to blockchain provider (private node)
      provider.value = new BrowserProvider(window.ethereum)
      chainId.value = (await provider.value.getNetwork()).chainId
      isConnected.value = true

      // Initialize contract instances
      if (signer.value) {
        timelineContract.value = new Contract(
          contractAddresses.timeline,
          timelineAbi,
          signer.value
        )
        uapcoinContract.value = new Contract(
          contractAddresses.uapcoin,
          uapcoinAbi,
          signer.value
        )
      }

      // Fetch current gas price
      await fetchGasPrice()
    } catch (err) {
      error.value = err.message
      isConnected.value = false
      throw err
    } finally {
      loading.value = false
    }
  }

  /**
   * Connect wallet (MetaMask or similar)
   */
  async function connectWallet() {
    loading.value = true
    error.value = null

    try {
      if (!window.ethereum) {
        throw new Error('Web3 wallet not detected')
      }

      // Request account access
      const accounts = await window.ethereum.request({
        method: 'eth_requestAccounts'
      })

      userAddress.value = accounts[0]

      // Get signer from provider
      if (provider.value) {
        signer.value = await provider.value.getSigner()
      }

      return userAddress.value
    } catch (err) {
      error.value = err.message
      throw err
    } finally {
      loading.value = false
    }
  }

  /**
   * Get current gas price
   */
  async function fetchGasPrice() {
    try {
      if (provider.value) {
        const feeData = await provider.value.getFeeData()
        gasPrice.value = feeData.gasPrice?.toString() || '0'
      }
    } catch (err) {
      console.error('Error fetching gas price:', err)
    }
  }

  /**
   * Estimate gas for a transaction
   */
  async function estimateTransactionGas(
    to: string,
    data: string,
    value: string = '0'
  ): Promise<string> {
    try {
      if (!provider.value || !signer.value) {
        throw new Error('Provider or signer not initialized')
      }

      const signerAddress = await signer.value.getAddress()
      const estimatedGasAmount = await provider.value.estimateGas({
        from: signerAddress,
        to,
        data,
        value
      })

      estimatedGas.value = estimatedGasAmount.toString()
      return estimatedGasAmount.toString()
    } catch (err) {
      console.error('Error estimating gas:', err)
      throw err
    }
  }

  /**
   * Claim daily coin drop
   */
  async function claimDailyDrop() {
    loading.value = true
    error.value = null

    try {
      if (!uapcoinContract.value) {
        throw new Error('UAPC contract not initialized')
      }

      const tx = await uapcoinContract.value.claimDailyDrop()
      const receipt = await tx.wait()

      return receipt
    } catch (err) {
      error.value = err.message
      throw err
    } finally {
      loading.value = false
    }
  }

  /**
   * Get user's UAPC balance
   */
  async function getUAPCBalance(): Promise<string> {
    try {
      if (!uapcoinContract.value || !userAddress.value) {
        return '0'
      }

      const balance = await uapcoinContract.value.balanceOf(userAddress.value)
      return balance.toString()
    } catch (err) {
      console.error('Error fetching UAPC balance:', err)
      return '0'
    }
  }

  /**
   * Get user's staked balance
   */
  async function getStakedBalance(): Promise<string> {
    try {
      if (!uapcoinContract.value || !userAddress.value) {
        return '0'
      }

      const staked = await uapcoinContract.value.stakedBalance(userAddress.value)
      return staked.toString()
    } catch (err) {
      console.error('Error fetching staked balance:', err)
      return '0'
    }
  }

  /**
   * Stake UAPC tokens
   */
  async function stakeTokens(amount: string) {
    loading.value = true
    error.value = null

    try {
      if (!uapcoinContract.value) {
        throw new Error('UAPC contract not initialized')
      }

      const tx = await uapcoinContract.value.stake(amount)
      const receipt = await tx.wait()

      return receipt
    } catch (err) {
      error.value = err.message
      throw err
    } finally {
      loading.value = false
    }
  }

  /**
   * Unstake UAPC tokens
   */
  async function unstakeTokens(amount: string) {
    loading.value = true
    error.value = null

    try {
      if (!uapcoinContract.value) {
        throw new Error('UAPC contract not initialized')
      }

      const tx = await uapcoinContract.value.unstake(amount)
      const receipt = await tx.wait()

      return receipt
    } catch (err) {
      error.value = err.message
      throw err
    } finally {
      loading.value = false
    }
  }

  /**
   * Claim staking rewards
   */
  async function claimStakingRewards() {
    loading.value = true
    error.value = null

    try {
      if (!uapcoinContract.value) {
        throw new Error('UAPC contract not initialized')
      }

      const tx = await uapcoinContract.value.claimRewards()
      const receipt = await tx.wait()

      return receipt
    } catch (err) {
      error.value = err.message
      throw err
    } finally {
      loading.value = false
    }
  }

  /**
   * Create timeline entry
   */
  async function createTimelineEntry(
    title: string,
    contentHash: string,
    mediaHash: string = ''
  ) {
    loading.value = true
    error.value = null

    try {
      if (!timelineContract.value) {
        throw new Error('Timeline contract not initialized')
      }

      const tx = await timelineContract.value.createEntry(
        title,
        contentHash,
        mediaHash,
        userAddress.value,
        0 // cost handled by UAPCoin separately
      )

      const receipt = await tx.wait()
      return receipt
    } catch (err) {
      error.value = err.message
      throw err
    } finally {
      loading.value = false
    }
  }

  /**
   * Verify timeline entry
   */
  async function verifyTimelineEntry(entryId: number) {
    loading.value = true
    error.value = null

    try {
      if (!timelineContract.value) {
        throw new Error('Timeline contract not initialized')
      }

      const tx = await timelineContract.value.verifyEntry(entryId)
      const receipt = await tx.wait()

      return receipt
    } catch (err) {
      error.value = err.message
      throw err
    } finally {
      loading.value = false
    }
  }

  /**
   * Reject timeline entry
   */
  async function rejectTimelineEntry(entryId: number) {
    loading.value = true
    error.value = null

    try {
      if (!timelineContract.value) {
        throw new Error('Timeline contract not initialized')
      }

      const tx = await timelineContract.value.rejectEntry(entryId)
      const receipt = await tx.wait()

      return receipt
    } catch (err) {
      error.value = err.message
      throw err
    } finally {
      loading.value = false
    }
  }

  /**
   * Get timeline entry
   */
  async function getTimelineEntry(entryId: number) {
    try {
      if (!timelineContract.value) {
        throw new Error('Timeline contract not initialized')
      }

      const entry = await timelineContract.value.getEntry(entryId)
      return entry
    } catch (err) {
      console.error('Error fetching timeline entry:', err)
      throw err
    }
  }

  /**
   * Get verification score for entry
   */
  async function getVerificationScore(entryId: number): Promise<number> {
    try {
      if (!timelineContract.value) {
        return 0
      }

      const score = await timelineContract.value.getVerificationScore(entryId)
      return Number(score)
    } catch (err) {
      console.error('Error fetching verification score:', err)
      return 0
    }
  }

  /**
   * Get total number of timeline entries
   */
  async function getTotalTimelineEntries(): Promise<number> {
    try {
      if (!timelineContract.value) {
        return 0
      }

      const total = await timelineContract.value.getTotalEntries()
      return Number(total)
    } catch (err) {
      console.error('Error fetching total entries:', err)
      return 0
    }
  }

  /**
   * Check if wallet is on correct chain
   */
  function isCorrectChain(expectedChainId: number): boolean {
    return chainId.value === expectedChainId
  }

  return {
    provider,
    signer,
    userAddress,
    chainId,
    isConnected,
    loading,
    error,
    timelineContract,
    uapcoinContract,
    gasPrice,
    estimatedGas,
    initializeBlockchain,
    connectWallet,
    fetchGasPrice,
    estimateTransactionGas,
    claimDailyDrop,
    getUAPCBalance,
    getStakedBalance,
    stakeTokens,
    unstakeTokens,
    claimStakingRewards,
    createTimelineEntry,
    verifyTimelineEntry,
    rejectTimelineEntry,
    getTimelineEntry,
    getVerificationScore,
    getTotalTimelineEntries,
    isCorrectChain
  }
})
